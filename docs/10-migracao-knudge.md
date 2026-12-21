# 10 — Migração do knudge

**Status: determinação datada.** Revisão de `knudge 0.6.7`, commit `d837b82` (2026-11-23), feita em
2026-12-18. Não é selo: o knudge é um produto local (CLI, `publish = false`, um workspace fechado);
o AUY é um conjunto de bibliotecas publicáveis, multi-workspace, com contrato de MSRV e superfície
pública. Nada aqui é copiado sem essa diferença na conta.

O knudge aparece aqui como origem histórica. Nenhuma regra deste corpus depende dele: a norma vive
nos documentos 00–09 e 11–14 e nos templates, e o que foi decidido migrar já está aplicado. Este
arquivo preserva a matriz e as rejeições.

O que foi revisado no knudge: `Cargo.toml`, `clippy.toml`, `rustfmt.toml`, `deny.toml`,
`rust-toolchain.toml`, `.cargo/config.toml`, `.gitattributes`, `_typos.toml`, `Makefile`,
`.github/workflows/ci.yml`, `scripts/check_file_length.sh`, `AGENTS.md`,
`plan/implementation/14_revisao_tecnica.md` (R01–R45), `15_clippy_config.md`,
`13_testes_qualidade.md`, `wiki/specs/{determinismo,erros}.md`, `D92`, `DIVERGENCES.md`,
`17_matriz_aceitacao.md`, `fuzz/` e os testes de golden/miri do workspace.

## 1. Critério

Uma prática migra quando:

1. respeita o piso MAIA (correção, confiança, acessibilidade, determinismo, ferramenta fechada);
2. melhora a ergonomia ou a verificabilidade sem alongar o caminho correto;
3. é portátil para um crate que publica, com MSRV própria e sem o contexto do knudge;
4. tem custo de manutenção menor que o problema que evita.

Decisões: **MIGRAR** (vem como está, com ajuste de vocabulário), **ADAPTAR** (a ideia vem, a forma
muda pelo contexto AUY), **REJEITAR** (é identidade do knudge ou conflita com contrato AUY).

## 2. Matriz de determinação

### 2.1 Toolchain, lints e formatação

|Item|Evidência no knudge|Valor|Decisão|Destino no corpus|
|---|---|---|---|---|
|Limiares de complexidade/tamanho (`cognitive=15`, `lines=60`, `args=5`, `nesting=3`, `trait-bounds=3`)|`clippy.toml:43-51`|Funções curtas, testáveis, legíveis|**MIGRAR**|`docs/01`, `templates/clippy.toml`|
|`max-fn-params-bools = 0`, `max-struct-bools = 1`|`clippy.toml:58-59`|Bool vira enum com semântica|**MIGRAR**|idem|
|`excessive-nesting-threshold = 3`|`clippy.toml:47`|Profundidade máxima baixa|**MIGRAR**|idem|
|`single-char-binding-names-threshold = 2`, `min-ident-chars-threshold = 2` + allowlist|`clippy.toml:50-55`|Nome mínimo sem brigar com `i`, `id`, `ok`|**MIGRAR**|idem|
|`disallowed-types` com motivo (`Rc`, `Weak`, `RefCell`, `Cell`, `LinkedList`, `HashMap`, `HashSet`)|`clippy.toml:114-122`|Fecha `Send/Sync` e determinismo de iteração|**MIGRAR**|idem|
|`disallowed-methods` (`transmute`, `forget`, `zeroed`, `uninitialized`, `from_raw_parts`, `ptr::*`, `env::*`, `now`, `exit`)|`clippy.toml:124-140`|Confina `unsafe` e força portas de relógio/ambiente|**MIGRAR**|idem|
|`disallowed-macros` (`dbg`, `todo`, `unimplemented`, `unreachable`, `panic`)|`clippy.toml:142-148`|Defesa em profundidade|**MIGRAR**|idem|
|`disallowed-fields` (lint ligada, lista vazia)|`Cargo.toml:99`, `clippy.toml:150`|Fecha a porta antes de precisar|**MIGRAR**|idem|
|`await-holding-invalid-types` (locks, `Ref`, `RefMut`, `parking_lot`)|`clippy.toml:87-96`|Guard não atravessa `.await`|**MIGRAR**|idem|
|`arithmetic-side-effects-allowed` (`Wrapping`, `Saturating`, floats, atômicos)|`clippy.toml:99-104`|Só isenta o que não faz panic por overflow|**MIGRAR**|idem|
|`accept-comment-above-attributes/statement = false`|`clippy.toml:10-11`|`// SAFETY:` colado ao bloco|**MIGRAR**|idem|
|`standard-macro-braces`|`clippy.toml:163-173`|Chaves uniformes por macro|**MIGRAR**|idem|
|`enforce-iter-loop-reborrow`, `lint-commented-code`, `warn-on-all-wildcard-imports`, `module-items-ordered-within-groupings = "all"`, `upper-case-acronyms-aggressive`|`clippy.toml:33-40`|Menos reborrow implícito, código comentado e import aberto|**MIGRAR**|idem|
|`max-include-file-size = 262144`, `too-large-for-stack = 200`, `vec-box-size-threshold`, `unnecessary-box-size`, `large-error-threshold`|`clippy.toml:69-71`, `:63-64`|Recursos com teto|**MIGRAR**|idem|
|`check-incompatible-msrv-in-tests`, `check-private-items`, `inherent-impl-lint-scope = "crate"`, `missing-docs-allow-unused = false`|`clippy.toml:76-83`|MSRV também no teste; doc no privado|**MIGRAR**|idem|
|`allowed-scripts = ["Latin"]`, `ignore-interior-mutability = ["bytes::Bytes"]`|`clippy.toml:185`, `:191`|Identificador e `Bytes` previsíveis|**MIGRAR**|idem|
|`suppress-restriction-lint-in-const = false`, `verbose-bit-mask-threshold`, `const-literal-digits-threshold`, `literal-representation-threshold`|`clippy.toml:106-109`|Restriction vale em `const`|**MIGRAR**|idem|
|`allow-comparison-to-zero`, `allow-exact-repetitions`, `allowed-prefixes`, `matches-for-let-else`|`clippy.toml:180-184`, `:192`|Mantém defaults bons|**MIGRAR** (explícito)|idem|
|`unused_footnote_definition = "deny"` (rustdoc 1.99)|`Cargo.toml:58`|Nota de rodapé sem referência é erro|**MIGRAR**|`templates/lints.toml`|
|`redundant_homepage = "deny"` (cargo 1.100)|`Cargo.toml:54`|Metadado duplicado|**MIGRAR**|idem|
|`assert_is_empty = "allow"` com justificativa|`Cargo.toml:131-133`|`assert!(x.is_empty())` é o idioma certo|**MIGRAR**|idem|
|`avoid-breaking-exported-api = false`|`clippy.toml:75`|Crate interno aceita sugestão dura|**REJEITAR** na superfície publicável; manter `true`|`docs/01`|
|MSRV `1.100`|`rust-toolchain.toml`, `clippy.toml:74`|Contexto do knudge|**REJEITAR**: AUY tem MSRV 1.92, pin 1.100|`docs/01`|
|`arithmetic_side_effects = "warn"`, `cast_precision_loss = "warn"`|`Cargo.toml:85`, `:90`|Com `-D warnings` vira erro|**REJEITAR**: AUY já nega, que é mais estrito e independente de `-D warnings`|`templates/lints.toml`|
|`unsafe_code = "deny"` com adaptador exceção|`Cargo.toml:32`|Adaptador pode precisar|**ADAPTAR**: AUY usa `forbid` na biblioteca e na superfície; o adaptador que precisa de `unsafe` declara bloco próprio (`deny` + `#[allow(unsafe_code)]` pontual com `// SAFETY:`), ADR e miri, como exceção registrada ao `lint.sync`|`docs/01`|

### 2.2 Verificação, CI e scripts

|Item|Evidência no knudge|Valor|Decisão|Destino|
|---|---|---|---|---|
|`.cargo/config.toml` com `min-publish-age = "7 days"`|`.cargo/config.toml:1-4`|Versão recém-publicada não entra na resolução|**MIGRAR**|`docs/01`, `templates/cargo-config.toml`|
|Gate de 500 linhas por arquivo editável|`scripts/check_file_length.sh`, `AGENTS.md:20`|Arquivo pequeno, fatiado por responsabilidade|**ADAPTAR** (testes/docs/config incluídos; gerados e lockfiles isentos)|`docs/02`, `docs/07`, [16](16-limite-de-500-linhas.md), `templates/check_file_length.sh`|
|Vocabulário de alvos (`fmt`, `clippy`, `test`, `doc`, `deny`, `audit`, `machete`, `typos`, `miri`, `fuzz`, `coverage`, `bench`, `ci`)|`Makefile:7-8`|Uma interface previsível entre crates|**ADAPTAR**: contrato de runner, sem exigir `make`|`docs/02`|
|CI em jobs separados (`check`, `windows`, `supply-chain`, `miri`, `fuzz`)|`.github/workflows/ci.yml`|Falha localizada, paralelismo|**ADAPTAR** ao runner de cada crate|`docs/02`, `templates/ci.yml`|
|`RUSTFLAGS: -D warnings` no CI|`ci.yml:12`|Warning é erro também no teste|**MIGRAR**|`docs/02`|
|Miri smoke (suíte mínima, `-Zmiri-disable-isolation`, `PROPTEST_DISABLE_FAILURE_PERSISTENCE`)|`ci.yml:55-74`, `tests/miri_smoke.rs`|Cobre UB sem rodar 600 testes sob interpretação|**MIGRAR**|`docs/03`|
|Fuzz smoke de 30 s por alvo, workspace excluído|`ci.yml:76-92`, `fuzz/`|Parser hostil contínuo sem bloquear o PR|**MIGRAR**|`docs/03`, `docs/02`|
|`loom` só quando há primitiva concorrente em memória|`13_testes_qualidade.md:120-122`|Recusa honesta quando não se aplica|**MIGRAR** (a regra)|`docs/03`|
|Benchmark e cobertura como observação, nunca gate|`13_testes_qualidade.md:83`, `:97`, `:125`|Número não vira meta|**MIGRAR**|`docs/02`|
|`typos` no CI e no runner|`Makefile:90-95`, `ci.yml:53`|Erro ortográfico em doc pt-BR|**MIGRAR**|`docs/02`, `docs/04`, `templates/typos.toml`|
|`.gitattributes` com LF global + binários + linguist|`.gitattributes`|Bytes determinísticos entre plataformas|**MIGRAR** (sem o bloco do `.knudge/`)|`docs/07`, `templates/gitattributes`|

### 2.3 Testes

|Item|Evidência no knudge|Valor|Decisão|Destino|
|---|---|---|---|---|
|Golden do binário com normalização `<ROOT>`/`<NAME>`|`crates/knudge-cli/tests/golden.rs:1-90`|Snapshot estável sem caminho volátil|**MIGRAR**|`docs/03`|
|`DIVERGENCES.md`: borda × risco × mitigação × teste que trava|`wiki/specs/DIVERGENCES.md:10-11`|Onde o contrato mais óbvio não vale, fica registrado e provado|**MIGRAR**|`docs/04`|
|Matriz de aceite por verbo: pipe, `--json`, erro/exit, estado, teste|`plan/implementation/17_matriz_aceitacao.md`|Toda operação tem linha e prova|**MIGRAR**|`docs/04`|
|Crash-injection com `FaultyFs`|`13_testes_qualidade.md:43-48`, `wiki/specs/determinismo.md:52-59`|Atomicidade e recuperação provadas|**MIGRAR** (condicional a persistência)|`docs/03`|
|Stress concorrente em adaptadores reais|`13_testes_qualidade.md:36-41`, `:106-110`|Lost update, índice parcial, deadlock ABBA|**MIGRAR** (condicional)|`docs/03`|
|`proptest-regressions/` commitado|`crates/knudge-core/proptest-regressions/`|Regressão reproduzível|**MIGRAR** (confirmado)|`docs/03`|
|Sem `unwrap/expect/panic` em teste|`AGENTS.md:158-162`, `clippy.toml:16-19`|Teste também é código de contrato|**ADAPTAR**: padrão estrito; exceção transitória por ADR com validade|`docs/03`, `docs/08`|
|Teste em `src/<mod>/tests.rs`|`AGENTS.md:156`|Colocalizado|**REJEITAR** a troca: AUY usa `<assunto>.test.rs`, mesma propriedade|`docs/03`|
|Miri no core inteiro|`Makefile:97-105`|Cobertura de UB|**REJEITAR**: só smoke; a suíte funcional fica no check|`docs/03`|

### 2.4 Erros, logs e documentação

|Item|Evidência no knudge|Valor|Decisão|Destino|
|---|---|---|---|---|
|`ErrorKind::code()` estável + `exit_code()` + `retryable()` só `Timeout`|`wiki/specs/erros.md:9-38`|Contrato de máquina distinto da mensagem|**ADAPTAR** (sem `unsafe_blocked=9` até um módulo declarar)|`docs/06`|
|I/O sempre com `path` (`Error::io(path, source)`)|`erros.md:32`, R34|Contexto obrigatório|**MIGRAR**|`docs/06`|
|`lock_or_recover` via `PoisonError::into_inner` + `warn`, nunca `expect`|`erros.md:36-37`, R32|Poison não derruba processo|**MIGRAR**|`docs/06`|
|Resultado parcial + `warnings[]`; `strict` promove a erro|`erros.md:41-46` (R33)|Degradação honesta|**MIGRAR**|`docs/06`|
|EPIPE → exit 0|`erros.md:47-50` (D73)|Pipe fechado não é falha|**MIGRAR** (já no AGENTS AUY; agora com teste)|`docs/06`|
|Redator no layer de log, allowlist de campos, teste de segredo plantado|`AGENTS.md:144-151`, R20–R23|Privacidade antes da projeção|**MIGRAR** (via contrato `commons-auy`)|`docs/05`|
|Políticas com id `Rn` citadas no código e no plano|`14_revisao_tecnica.md`|Regra rastreável ao diff|**MIGRAR** (o corpus já usa ids)|`docs/00`|
|`wiki/`, `plan/` como estrutura de documentação|raiz|Organização própria do knudge|**REJEITAR**: AUY usa `/docs` canônico|`docs/04`|
|`MODULE.md` em prosa (sem front matter)|`crates/knudge-core/MODULE.md`|Formato do knudge|**REJEITAR**: o formato AUY é front matter + corpo|`docs/07`|

### 2.5 Supply chain e estrutura

|Item|Evidência no knudge|Valor|Decisão|Destino|
|---|---|---|---|---|
|`deny.toml` com `yanked = "deny"`, licenças allowlist, fonte única crates.io|`deny.toml`|Supply chain fechada|**MIGRAR**|já em `templates/deny.toml`|
|`[bans] deny = ["tokio", "reqwest", "hyper", "axum"]`|`deny.toml:33-39`|Núcleo local sem runtime pesado|**REJEITAR** no compartilhado: `router-auy` usa axum/tokio. A lista é por crate.|`docs/01`|
|`multiple-versions = "warn"`, `wildcards = "deny"`, `allow-wildcard-paths`|`deny.toml:28-32`|Mesma política AUY|**MIGRAR**|já no template|
|`Cargo.lock` commitado, `resolver = 3`, perfis de release|`Cargo.toml`|Reprodutibilidade|**MIGRAR**|já no template|
|`default-members` no workspace|`Cargo.toml:5`|Foco no binário principal|**ADAPTAR**: só em workspace com binário|`docs/07`|
|Scripts de versão/empacotamento/install|`scripts/*.sh`, `install.sh`|Release de binário|**ADAPTAR**: só para crate com binário; biblioteca usa `cargo package`|`docs/06`|

## 3. O que foi aplicado neste diff

- `templates/clippy.toml`: valores migrados (limiares, listas de proibição, `await-holding`, aritmética,
  estilo, MSRV 1.92).
- `templates/lints.toml`: `unused_footnote_definition`, `redundant_homepage`, `disallowed_fields`,
  `disallowed_macros`, `excessive_nesting`, `assert_is_empty` com razão.
- `templates/cargo-config.toml`: `min-publish-age`.
- `templates/gitattributes`: normalização LF e convenções de linguist.
- `templates/typos.toml`: verificação ortográfica para documentação pt-BR.
- `templates/check_file_length.sh`: gate de 500 linhas por arquivo editável, com raízes por argumento e isenções conforme [16](16-limite-de-500-linhas.md).
- `templates/ci.yml`: esqueleto de CI com jobs separados e smoke de miri/fuzz.
- Docs 01, 02, 03, 04, 06, 07 e o checklist: regras correspondentes.

## 4. Ordem de adoção por crate

1. **Configuração**: `clippy.toml`, bloco de lints, `.cargo/config.toml`, `.gitattributes`,
   `_typos.toml`. Rode `cargo clippy` nas duas configurações de features e registre a dívida.
2. **Gates baratos**: `typos`, tamanho de arquivo, `deny`, `machete`.
3. **Provas**: golden normalizado, `trybuild`, `DIVERGENCES.md`, matriz de aceite.
4. **Provas condicionais**: crash-injection e stress onde há persistência/concorrência; miri smoke
   onde há `unsafe`; fuzz nos parsers.
5. **Modelo de erro**: `ErrorKind`, `code()`, `exit_code()`, `retryable`, `warnings[]` + `strict`.
6. **CI**: separar jobs na mesma ordem do `verify`.

Cada passo é um diff revisável, com ADR quando muda contrato ou gate.

## 5. Limites

- O rigor do knudge foi validado no domínio dele: CLI local, um produto, sem superfície publicável.
  Semver, docs.rs, feature matrix e MSRV de consumidor são custos que o AUY tem e o knudge não.
- Números de cobertura, benchmark e overhead do knudge não são transferidos: cada crate mede os seus.
- Miri, fuzz e stress provam propriedades estreitas; não provam correção de domínio.
- O que não foi medido no AUY continua `manual pendente`; esta migração prova forma, não resultado.
