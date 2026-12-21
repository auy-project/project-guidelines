# 02 — Verificação

`verify` é o único sinal de pronto. Teste verde fora dele é informação. Este documento define como
um gate entra, roda e sai, e quais ferramentas de análise profunda são contrato em vez de sugestão.

## 1. Forma do verify

- Um comando por crate, declarado em `MODULE.md` → `commands.verify`
  (`repo verify module=X --strict`, `./run.sh verify`, `./tools/verify.sh`).
- Gates em **ordem fixa**, falhas **acumuladas**: o relatório termina com todos os gates quebrados,
  não com o primeiro.
- Saída em envelope: `stdout` é dado (`{success, command, data?, error?, warnings?}` com `--json`);
  `stderr` é log.
- `--strict` promove aviso a erro.
- Duas execuções seguidas, mesmo golden, sem flake.
- Base vermelha primeiro: se `verify` já falha antes da mudança, corrija a base antes de mudar
  comportamento.

## 2. Ordem canônica

```text
forma → lints → documentação → compilação → testes → dependências → API → pacote → prova → qualidade
```

|#|Gate|Ferramenta|Prova|
|---|---|---|---|
|1|`fmt.check`|`cargo fmt --all --check`|Estilo único, sem diff|
|2|`size.file_length`|`tools/check_file_length.sh`|Arquivo editável ≤ 500 linhas ([16](16-limite-de-500-linhas.md))|
|3|`lint.sync`|script de hash|Bloco de lints igual ao canônico|
|4|`lint.clippy`|`cargo clippy --all-targets --all-features -- -D warnings`|Sem lint, inclusive em teste|
|5|`lint.clippy.min`|`cargo clippy --all-targets --no-default-features -- -D warnings`|Núcleo compila sem adaptador|
|6|`doc.build`|`cargo doc --no-deps --all-features` com `RUSTDOCFLAGS="-D warnings"`|Link e exemplo de doc válidos|
|7|`doc.links`|checador de links relativos em `docs/`|Nenhum link morto, nenhum caminho absoluto|
|8|`doc.typos`|`typos` com `_typos.toml`|Nenhum erro ortográfico em doc/comentário|
|9|`test.unit`|runner|Casos puros colocalizados|
|10|`test.integration`|runner|Superfície pública entre crates|
|11|`test.compile_fail`|`trybuild`|Invariante de compilação garantida|
|12|`test.e2e`|harness do adaptador|Fluxo real ponta a ponta, local|
|13|`test.property`|`proptest`|Invariante sobre entrada gerada|
|14|`test.no_default`|`cargo test --no-default-features`|Núcleo testado sem feature|
|15|`deps.policy`|`cargo deny check`|Licença, advisory, fonte, ban|
|16|`deps.unused`|`cargo machete`|Nenhuma dependência morta|
|17|`feature.matrix`|`cargo hack check --each-feature`|Cada feature compila sozinha|
|18|`api.snapshot`|snapshot de API|Superfície não mudou sem revisão|
|19|`api.semver`|`cargo semver-checks`|Quebra de API é MAJOR|
|20|`manifest.identity`|`cargo metadata --no-deps`|Campos obrigatórios do crates.io presentes|
|21|`pkg.check`|`cargo package`|Tarball extraído compila|
|22|`pkg.dry_run`|`cargo publish --dry-run --locked`|Publicável sem upload|
|23|`proof.verus`|`cargo verus verify`|Spec Verus provada no núcleo (opt-in)|
|24|`proof.no_cheating`|`cargo verus verify -- --no-cheating`|Nenhum `assume` fora de trusted (opt-in)|
|25|`proof.fmt`|`verusfmt --check src/`|Estilo de prova único (opt-in)|
|26|`quality.sonar.token`|busca no repositório|Token só em secret|
|27|`quality.sonar`|`sonar-scanner` + quality gate|Análise no Sonar verde (CI)|
|28|`obs.instrument.coverage`|`tools/check_instrumentation.sh`|Todo crate AUY instrumenta ao menos uma operação (cobertura por função ainda não auditada)|
|29|`obs.instrument.skip_all`|`cargo test -p telemetry-auy`|Nenhum argumento capturado por `Debug`|
|30|`obs.instrument.targets`|`cargo test -p telemetry-auy`|Só `auy-<módulo>` e `.internal`|
|31|`obs.instrument.elapsed_ns`|`cargo test -p telemetry-auy`|Duração em ns; nada medido quando DEBUG off|
|32|`obs.instrument.ab_variant`|`cargo test -p telemetry-auy`|A/B é token enumerado no `MODULE.md`|

Gates 18–22 e 28–32 são obrigatórios em todo crate publicado; 23–25 só no crate que declarou Verus como
prova extra de caminho de alta criticidade; 26 é local e 27 roda no CI, onde há servidor. Gates
`msrv.check`, `miri.smoke`, `loom.concurrency`, `mutants.contract`, `fuzz.continuous` (contínuo,
fora do `verify`). Gates de deriva do crate são catalogados em [08](08-adocao.md) §3.

## 2.1 Relatório e estados

O relatório de `verify` é dado, não log. Cada gate registra
`{id, status, claim, not_proven, file, line, hint, ms}`:

- `status` é conjunto fechado: `pass`, `fail`, `not_verified`, `waived`.
- `not_verified` só existe em gate de evidência; `waived` mantém o achado no relatório e **nunca**
  conta como `pass` em `--strict`.
- `claim` é a invariante observada; `not_proven` é o teto do gate, mesmo verde. A afirmação
  composta não excede o teto do gate mais fraco que a sustenta.
- O relatório termina com os `not_proven` distintos, `data.waivers` e `data.not_run`
  (`{gate, required_at, reason}`) dos gates acima da camada de adoção; gate exigido pela
  superfície nunca aparece em `not_run`.
- A `catalog_version` do catálogo é impressa; gate segue `active → deprecated → removed`, com
  `deprecated_at`, `replaced_by` e `removed_at`.

Waiver é exceção registrada, não desligamento: `{gate, owner, reason, expires, residual, next}` no
front matter do `MODULE.md`. Waiver vencido, sem dono ou de gate fora do catálogo falha
`manifest.valid`; `manifest.valid` e `verify.only_gate` não são waiveráveis. A decisão que
justifica o waiver continua em ADR ([08](08-adocao.md) §4).

`repo verify --self-test` roda o par `bad`/`good` e a mutação de cada gate: gate que aceita o `bad`
não pode afirmar módulo pronto. O autor do diff não executa o próprio canário adversarial; o
verificador lê o artefato selado por caminho próprio, sem reusar a função que o gerou.

## 2.2 Plano de módulo e plano de crate

`repo verify module=X --strict` é o plano do módulo (MAIA): contrato, índice, fronteira, deriva,
despacho e produto. O `verify` deste corpus é o plano do crate (Rust): fmt, clippy, teste, doc,
dependência, API, pacote, prova e qualidade. Os dois se encontram no `commands.verify` do
`MODULE.md`: o `repo` do módulo chama o runner do crate. O catálogo de gates de módulo é fechado no
MAIA 19 e não é reproduzido aqui; o mapeamento está em [14](14-conformidade-maia.md).

## 2.3 Definição e anatomia de um gate (MAIA 27)

Um gate é afirmação executável sobre um artefato: `Gate = (id, claim, artifact, signal, verdict,
not_proven, owner, version)` e `Gate: Artifact × Context → Verdict`, com
`Verdict = Pass | Fail | NotVerified | Waived`; `not_run` não é veredito. Gate não é booleano,
teste, item de checklist nem selo: teste é testemunha, e vários testes podem sustentar um gate.

A anatomia tem cinco grupos: identidade (`id`, `claim`, `not_proven`), semântica (`artifact`,
`signal`, `verdict`), prova (`oracle`, `counterexample` `bad`/`good`, `ceiling`), governança
(`owner`, `version`, `layer`/`trigger`) e economia (`population`, `cost_avoided`). O Contrato de
Fronteira é a fonte de `claim` e `not_proven` para operações e invariantes
([06](06-superficie-publica.md) §4.2).

Três estágios, um comando: forma (gates de base e condicionais de conteúdo/produto) → evidência
(`evidence.semantic`, tri-estado) → liberação. Liberação **não é gate**: é ADR humana com riscos
residuais, dono e validade, exigida quando há `not_verified` ou `waived`. O resumo conta por
estado, e o relatório é dado, não verdade.

Anti-Goodhart: par `bad`/`good`, mutação, teste de remoção, independência do verificador, canário
adversarial fora do autor, nenhum afrouxamento no diff que precisa do gate e contraexemplo
executável.

Implementação em Rust: `enum GateId` fechado, `GateMeta` estático em `CATALOG` ordenado e `match`
exaustivo; nada de `Box<dyn Gate>` ou registro aberto. `Status` não inclui `NotRun` (`not_run` é
lista separada), `is_green()` só é verdadeiro para `Pass`, o relatório serializa pelo adaptador
(`serde`) no schema `gate-report/1`, `ms` não entra em golden, o artefato entra por referência e
nenhum gate escreve. Um teste de totalidade garante um `GateMeta` por `GateId`, sem duplicata e na
ordem do catálogo.

## 3. Contrato do runner

Cada crate tem um caminho único (`repo`, `run.sh`, `tools/verify.sh` ou equivalente). Qualquer que
seja o caminho, ele expõe os mesmos nomes e a mesma semântica:

|Alvo|Semântica|
|---|---|
|`fmt`|Formata ou verifica (`--check`)|
|`lint`|Clippy nos dois conjuntos de features, `-D warnings`|
|`doc`|Rustdoc com links e avisos como erro|
|`test`|Testes do workspace, incluindo doc-tests|
|`size`|Gate de tamanho de arquivo|
|`typos`|Ortografia|
|`deny` / `audit` / `machete`|Supply chain|
|`miri`|Smoke sob interpretação (nightly)|
|`fuzz`|Build/smoke dos alvos (nightly)|
|`coverage`|Observação, nunca gate|
|`bench`|Observação, nunca gate|
|`package`|Empacota e ensaia (`cargo package`, `publish --dry-run`)|
|`semver`|`cargo semver-checks` contra o baseline publicado|
|`proof`|`cargo verus verify --no-cheating` e `verusfmt --check` (opt-in)|
|`sonar`|`sonar-scanner` com quality gate bloqueante (CI)|
|`ci` / `verify`|Agrega os gates no `runner` do crate|

Não é obrigatório usar `make`: é obrigatório que o runner do crate ofereça esses nomes. Um segundo
runner na mesma raiz é segunda convenção.

## 4. Ferramentas de análise profunda

|Ferramenta|O que prova|Quando|Custo|
|---|---|---|---|
|`cargo clippy` (dois conjuntos de features)|Lint em código e teste|Sempre|Segundos|
|`cargo deny check`|Supply chain e advisory|Sempre|Segundos (DB em cache)|
|`cargo machete`|Dependência declarada e não usada|Sempre|Segundos|
|`cargo hack --each-feature`|Feature isolada compila|Sempre com 2+ features|Proporcional a N|
|`typos`|Ortografia de doc/comentário|Sempre|Segundos|
|`cargo semver-checks`|Compatibilidade da superfície|Superfície publicável, contra baseline|Minutos|
|`cargo verus`|Correção funcional sobre todas as entradas|Opcional: núcleo de alta criticidade com contrato de prova|Minutos|
|`sonar-scanner`|Tendência, duplicação, hotspots, QG|CI com servidor SonarQube|Minutos|
|`cargo public-api`|Diff exato de exports|Superfície publicável|Segundos|
|`cargo msrv verify`|MSRV declarada compila|Só quando o pin difere da MSRV|Minutos|
|`cargo nextest`|Runner paralelo e isolado|Opcional; o gate deve rodar com `cargo test` também|Segundos|
|`cargo llvm-cov`|Cobertura informativa|Relatório, nunca gate de percentual|Minutos|
|`cargo mutants`|Teste que detecta mutação|Condicional: dinheiro/auth/parser, escopo de arquivo|Minutos|
|`cargo miri`|UB em `unsafe`|Condicional: crate com `unsafe` (a biblioteca proíbe)|Minutos|
|`loom`|Interleaving de concorrência|Condicional: primitiva de sincronização própria|Minutos|
|`cargo fuzz`|Entrada hostil, contínuo|Contínuo em `fuzz/`, nightly, fora do `verify`|Horas|
|`kani`|Prova de invariante nomeada|Experimental, só com ADR e alvo declarado|Minutos|

Regras:

- Ferramenta que exige rede não é gate de `verify`; se inevitável, DB fixado por versão/hash.
- Cobertura é evidência, não meta: percentual nunca vira gate, porque o caminho barato para subir é
  testar o trivial.
- Mutante sobrevivente é achado de teste, não de ferramenta: corrija o teste ou registre a exceção.
- `miri`/`loom`/`kani` não substituem teste de comportamento; provam uma propriedade estreita.
- Benchmark é observação: nenhum ganho é afirmado sem baseline, commit e instrumento; o conjunto de
  práticas está em [13](13-otimizacao-determinismo-e-garantia.md).
- Verus, quando adotado, prova correção sobre a spec; Sonar mede tendência. Nenhum dos dois substitui teste
  comportamental nem `verify`.

### 4.1 Miri e fuzz: smoke, não suíte

- `miri` roda uma suíte mínima e dedicada (`tests/miri_smoke.rs`, segundos), nunca a suíte inteira
  sob interpretação. Flags típicas: `MIRIFLAGS="-Zmiri-disable-isolation"` quando a proptest chama
  `getcwd`, e `PROPTEST_DISABLE_FAILURE_PERSISTENCE=1` para não gravar regressão no runner.
- `fuzz` roda smoke de 30 s por alvo no CI e contínuo fora dele; `fuzz/` é workspace excluído e
  nightly. Crash vira fixture de regressão determinística.
- `loom` só entra quando há primitiva concorrente em memória; sincronização por arquivo é coberta
  por stress de adaptador real.

## 5. Features e configurações

Todo crate com feature roda o gate em duas configurações:

```bash
cargo test --workspace --all-features --locked
cargo test --workspace --no-default-features --locked
```

`--locked` sempre. `Cargo.lock` é commitado mesmo em biblioteca: o gate reproduz.

Matriz de features cresce só com evidência: `--each-feature` é o padrão; `--feature-powerset` só
quando a interação entre features é o risco (e o custo couber no orçamento).

## 6. Remoção de gate

Depois que o gate fica verde, injete a falha que ele deveria pegar e desligue-o isoladamente. Se
nada muda em diff, erro ou custo, o gate sai da matriz. O resultado do teste de remoção vai para o
ADR do gate.

## 7. Evidência

- Nunca afirme que um comando rodou sem o artefato (saída, log, relatório, commit).
- Relatório de verificação declara: comando, commit, toolchain, resultado e o que **não** foi medido.
- Nenhum gate concede selo de segurança, acessibilidade, correção de domínio ou desempenho sob carga.
- Achado pré-existente de outra área: mencione, não conserte sem pedido.

## 8. CI

Template em [`templates/ci.yml`](../templates/ci.yml). Regras:

- CI roda os mesmos comandos do `verify` local, na mesma toolchain pinada; exceções são só as
  declaradas no `MODULE.md` (prova Verus completa quando declarada e SonarQube, [12](12-verificacao-formal-e-qualidade.md) §5).
- CI não é fonte de regra nova: se o CI roda algo que o `verify` não roda e o `MODULE.md` não
  declara, o `MODULE.md` está incompleto.
- `RUSTFLAGS="-D warnings"` no ambiente: warning é erro também fora do clippy.
- Jobs separados por natureza (`check`, `supply-chain`, `package`, `semver`, `docs`, `verus`,
  `sonar`, `miri-smoke`, `fuzz-smoke`, `publish`): falha localizada e paralela.
- Actions pinadas por commit SHA no repositório real; toolchain vem do `rust-toolchain.toml`.
- Cache de build não pode mudar o resultado; `--locked` e toolchain fixa garantem.
- Gate de CI que depende de segredo usa ambiente nomeado e menor privilégio; nenhum segredo em log.

## 9. Não fazer

- Não rodar a suíte inteira quando um teste do módulo cobre a mudança.
- Não criar gate por preferência, sem sinal e sem teste de remoção.
- Não deixar gate depender de relógio, aleatoriedade, rede ou ordem de execução.
- Não usar `|| true`, `continue-on-error` ou supressão de saída para ficar verde.
- Não reportar verde de um gate que não rodou após a última edição.
- Não tratar cobertura, benchmark ou badge externo como prova de qualidade.
