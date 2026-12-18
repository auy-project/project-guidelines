# 08 — Adoção

Padrão que ninguém aplica é prosa. Este documento define como um crate sai de "existe" para
"verificado", sem big bang e sem exceção silenciosa.

## 1. Três escadas

Adoção, maturidade e evidência de produto respondem perguntas diferentes e não se substituem
(MAIA 16 §1):

|Escada|Pergunta|Quem declara|Valores|
|---|---|---|---|
|Adoção|Quanto rigor eu adoto agora?|`MODULE.md` → `adoption`|C1 `core` · C2 `system` · C3 `critical`|
|Maturidade|Onde o módulo está hoje?|`repo verify` observa|L0 · L1 · L2 · L3 · L4|
|Evidência|O que posso afirmar sobre uso real?|Registro de evidência|E0 · E1 · E2 · E3 · E4|

**Adoção** é escopo declarado de rigor, não selo: decide o que `--strict` exige no módulo. Sem
declaração vale `core`, a afirmação mais fraca. Artefato que aparece força o gate correspondente
em qualquer camada: segundo módulo força `boundary.*`; superfície de produto força `semantic.*` e
`evidence.semantic`; afirmação E2+ força `evidence.semantic`. Rebaixar a camada no mesmo diff que
removeria um gate exige decisão ligada ao diff e revisão do dono do gate. `--strict` imprime
`not_run` (`{gate, required_at, reason}`) para o que ficou acima da camada; gate exigido pela
superfície nunca aparece nele.

|Camada|Caso de uso|Teto de evidência|Alvo de maturidade|
|---|---|---|---|
|C1 `core`|Protótipo, módulo único, biblioteca pequena, uma pessoa, erro barato|E0–E1 (E2+ se declarado e pago)|L1–L2|
|C2 `system`|Produto real, time pequeno, vários módulos, usuários externos|E1–E2 (E3 se declarado e pago)|L3|
|C3 `critical`|Domínio regulado, infraestrutura crítica, biblioteca muito consumida, auditoria|E2–E4 conforme a afirmação|L4|

**Maturidade** é leitura do presente: L0 código sem contrato verificável · L1 `MODULE.md`, envelope
e exits congelados · L2 caso de uso por verbo, root, relógio/id injetados, teste colocalizado · L3
gerador, índice, gates de fronteira e `ctx` orçado · L4 despacho por dado e AST com projeções
exaustivas quando há gatilho. Um módulo C1 pode chegar a L4 e um C3 pode estar em L1.

**Evidência de produto** é declarada, nunca presumida: E0 nenhum instrumento · E1 automação
(`SemanticNode`, projeções, contraste, alvos, foco, `lang`) · E2 especialista em tecnologia
assistiva · E3 pessoas afetadas com dataset pré-registrado, baseline e variância · E4 estudo
longitudinal. Nenhum gate promove E1 a universal; o registro é `exclusion-evidence/1` (MAIA 22 §8).

Nível não é selo de correção de domínio, segurança real ou uso por todas as populações: prova
forma, não resultado.

O AUY adota C3 por padrão: todo `MODULE.md` declara `adoption: critical`, acima do default `core`
do MAIA. É política local declarada, não mudança do manifesto; rebaixar exige ADR ligada ao diff.
Em C3, o módulo deve entregar plano adversarial, runbook, rollback, proveniência de dependência e
liberação assinada quando a entrega é consequente (MAIA 16 §1).

## 2. Ordem de migração de um crate

```text
inventário → raiz de configuração → docs → testes → telemetria → superfície → gates → ADR
```

1. **Inventário.** Rode o gate atual e anote a base vermelha. Não conserte comportamento ainda.
2. **Raiz.** Copie `templates/rust-toolchain.toml`, `rustfmt.toml`, `clippy.toml`, `lints.toml`,
   `deny.toml`; alinhe MSRV, perfis e `Cargo.lock`.
3. **Docs.** Crie `docs/` canônico; mova o que existe para `design/`, `ref/`, `usage/`, `ops/`;
   marque status; gere derivados.
4. **Testes.** Adote `.test.rs` colocalizado, `tests/ui` com cabeçalho de invariante, golden com
   sidecar. Não reescreva teste que já prova comportamento.
5. **Telemetria.** Declare campos no `MODULE.md`; aplique `#[instrument(skip_all, fields(...))]`;
   teste redação; meça overhead.
6. **Superfície.** Extraia `<module>-auy`; mova reexport para ela; gate `surface.exports`.
7. **Gates.** Ligue um por vez, com teste de remoção. Remova o que não muda diff, erro ou custo.
8. **ADR.** Registre a adoção, exceções e o nível alcançado no mesmo diff.

Migração é diff revisável por passo, não reescrita. Crate que já tem forma (router, html, template,
css) mantém o que funciona e alinha o que diverge.

## 3. Gates de deriva

|Gate|Compara|Falha quando|
|---|---|---|
|`lint.sync`|Hash do bloco de lints com o canônico|Nível ou allowlist divergiu|
|`toolchain.sync`|`rust-toolchain.toml`, `rustfmt.toml`, `clippy.toml`|Template mudou e o crate não|
|`doc.structure`|Árvore de `docs/` permitida|Pasta/arquivo fora do padrão|
|`doc.links`|Links relativos e âncoras|Link morto ou absoluto para o próprio repo|
|`surface.exports`|`public.contracts` × `cargo public-api`|Item público fora do manifesto ou vice-versa|
|`obs.instrument.skip_all`|`#[instrument]` sem `skip_all`|Fragmento de instrumentação inseguro|
|`obs.no_sensitive_fields`|Lista proibida em `fields(...)`/evento|Senha, token, cookie, e-mail… no nome|
|`test.located`|Sufixo/local do teste|Teste fora do papel|
|`determinism.injected`|`now`, `rand`, `env`, `new`, `resolve`, `Instance` em caso de uso|Injeção ausente|
|`version.baseline`|Versão do checkout × última publicada|Versão regride ou repete uma já publicada|
|`adoption.declared`|`MODULE.md` → `adoption` × política|Campo ausente, inválido, ou abaixo de `critical` sem ADR ligada ao diff|

Gate de deriva é barato e determinístico; roda no `verify` do crate.

Este é o catálogo dos gates de deriva; [02](02-verificacao.md) mantém a ordem canônica do `verify`.

## 4. Exceções

Exceção é decisão, não esquecimento:

- ADR em `docs/adr/` do crate com dono, motivo, população afetada, alternativa e gatilho de
  reavaliação.
- Validade declarada; expirou, volta a ser falha.
- Exceção não desliga o padrão para outros crates.
- Exceção não pode violar camada superior (manifesto, `MODULE.md`).

## 5. Reference implementations

Quando o padrão já existe em algum crate, ele é a referência de forma:

|Assunto|Crate de referência|
|---|---|
|Toolchain, lints, deny, perfis|`router-auy`|
|`docs/adr`, derivados, índice, evidência|`html-auy` |
|Superfície + macros + golden|`template-auy`|
|Runner único (`./run.sh`) e medição|`css-auy`|
|Política de telemetria e redação|`commons-auy`|
|Prova formal opcional (Verus) e quality gate (Sonar)|`<module>-core` com escopo opt-in declarado + job de CI|

Referência é exemplo de forma, não autoridade: `MODULE.md` e este corpus vencem.

## 6. Como mudar um padrão

1. Abra o problema com o custo atual (o que dói, para quem).
2. Escreva a regra no documento e no template juntos.
3. Aplique no crate de referência e meça.
4. Crie o gate mecânico quando possível.
5. Registre ADR no crate de referência e nos afetados.
6. Remova a variante antiga: não mantenha as duas.

Divergência entre template e crate real é achado: corrija um dos dois no mesmo diff.

## 7. Definition of done de adoção

- `MODULE.md` completo e nível declarado.
- `verify --strict` verde duas vezes seguidas, mesmo golden.
- Nenhum gate sem teste de remoção.
- `docs/` canônico, links vivos, derivados por comando.
- Telemetria com redação testada e overhead medido.
- Superfície com `public.contracts` igual ao export real.
- Grafo publicado com `cargo package`, `publish --dry-run`, semver-checks e tag `vX.Y.Z`.
- Política de versão, identidade e release: [11](11-publicacao-semver.md).
- Núcleo verificado com `--no-cheating` e `verusfmt --check` verdes quando Verus foi declarado; quality gate do Sonar verde.
- Exceções com ADR e validade.
- Relatório final: comando, commit, toolchain, resultado e o que não foi medido.

## 8. Não fazer

- Migração big bang.
- Ligar gate sem baseline nem teste de remoção.
- Declarar nível sem comando que prove.
- Exceção sem ADR ou sem expiração.
- Manter duas convenções "por um tempo".
- Copiar template sem adaptar MSRV, feature e dependência.
