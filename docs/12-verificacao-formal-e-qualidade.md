# 12 — Verificação formal e qualidade contínua

**Status: contrato.** Base: skills `verus` (Verus 0.0.0-2026-12-13-1030, Rust 1.100.1, Z3 4.16.0)
e `sonarqube` (Community Build 26.12). SonarQube é análise contínua de todo projeto AUY; Verus é
prova extra **opcional**, reservada a caminhos de alta criticidade.

## 1. Por que

O propósito principal do AUY é a garantia de falha em tempo de compilação: o erro potencial aparece
no compilador, não no deploy. Três camadas, cada uma com alcance diferente:

|Camada|Garante|Não garante|
|---|---|---|
|Tipos e API|O que o compilador recusa (newtype, trait selada, `#[non_exhaustive]`)|Regra de negócio|
|Verus (opcional)|Correção funcional sobre todas as entradas do núcleo anotado|Desempenho, OOM, terminação de `exec`, UB fora do verificado, I/O e adaptadores|
|SonarQube|Tendência de issues, duplicação, hotspots, cobertura importada|Correção, contrato ou compatibilidade|

Nenhuma camada substitui `verify`, teste comportamental ou SemVer.

## 2. Verus (opcional, caminhos de alta criticidade)

Verus não é gate padrão. Adote-o só quando o custo se paga: algoritmo com invariante de estado,
propriedade universal que o tipo não carrega ou código adjacente a `unsafe`. Enum fechado,
validador de texto e comparação de bytes já são cobertos por tipos, exaustividade e fixtures
`tests/ui`; especificá-los com Verus duplica a regra sem acrescentar garantia de produto.

- O módulo declara no `MODULE.md` o opt-in, o motivo, o(s) crate(s) com
  `[package.metadata.verus] verify = true`, as funções cobertas e a fronteira `trusted`.
- Fechar a prova é ligar spec à implementação por pós-condição. Lemas sobre modelo abstrato
  desconectado são dívida declarada, não garantia de comportamento.
- A verificação começa pelo núcleo puro (`<module>-core`): é onde vive a regra, sem I/O nem
  `async` (não suportado). O adaptador fica na borda não verificada.
- Modelo primeiro: `View`/spec do estado abstrato antes da implementação; specs relacionais,
  documentadas, sem duplicar a mesma propriedade em `requires`, `ensures` e invariante.
- API pública pequena e sem `requires` quando possível: type invariant encapsula bem-formação;
  `requires` fica em função interna.
- `assume`, `admit`, `external_body` e `assume_specification` só em módulo `#[verus::trusted]`,
  documentado item a item. A TCB é código a auditar, não lixo.
- CI roda `--no-cheating`, `verusfmt --check` e a versão fixada do Verus (release semanal ou
  commit), nunca `latest`, somente no crate que optou.
- Código anotado continua compilando com `cargo build` normal (ghost erasure);
  `#[cfg(verus_only)]` só para `use` e atributos, nunca para código.
- O README do crate diz o que é verificado, com quais premissas e como reproduzir.
- A instalação do Verus não altera o pin do projeto (`rust-toolchain.toml`): o release traz o próprio compilador.

Comandos (somente no crate com opt-in):

```bash
cargo verus verify -p <module>-core -- --no-cheating
verusfmt --check src/
cargo build --workspace --locked      # prova que a erasure não quebrou o consumidor
```
Instalação: release fixada com checksum conferido e o Z3 da release; o procedimento fica no
`MODULE.md` e é o mesmo no CI e no ambiente local.

Gates opcionais: `proof.verus`, `proof.no_cheating`, `proof.fmt`.

## 3. SonarQube (requisito)

- `sonar-project.properties` versionado na raiz: `sonar.projectKey` único, `sonar.sources`,
  `sonar.tests`, `sonar.sourceEncoding=UTF-8`, exclusões só de derivado/gerado; template em
  [`templates/sonar-project.properties`](../templates/sonar-project.properties).
- Token no secret do runner (`SONAR_TOKEN`), URL em variável (`SONAR_HOST_URL`); nunca no arquivo.
  Token de projeto com só *Execute Analysis*; vazou, revogue.
- A análise roda no CI com checkout completo (histórico alimenta blame e new code). O Community
  Build analisa a main, sem decorar PR; o job falha com quality gate vermelho (ação oficial de
  quality gate, timeout 300 s).
- Gate mínimo: nenhum bug/vulnerabilidade nova, hotspots revisados, duplicação ≤ 3%. Cobertura
  importada é observação, nunca gate de percentual ([02](02-verificacao.md) §4); condição de
  cobertura exige ADR.
- Sonar não substitui `verify`, a prova opcional ou SemVer: mede tendência, não prova.

Gates: `quality.sonar.token` (repositório limpo), `quality.sonar` (CI).

## 4. Garantia de falha

- Invariante do `MODULE.md` fecha por uma prova nomeada: fixture compile-fail (`tests/ui`),
  impossibilidade de tipo ou spec Verus quando o módulo optou por ela. Invariante sem prova é dívida declarada.
- Todo teste de sucesso tem par de falha quando a falha é possível: entrada inválida rejeitada em
  compilação ou erro estruturado em execução. `#[should_panic]` só para pânico declarado no
  contrato.
- A fixture falha pelo motivo declarado, não em cascata; `ui-pass` prova o que deve compilar.
- O texto do diagnóstico é contrato: lista opções válidas, não ecoa segredo e resolve em ≤ 2 passos.

## 5. Orçamento e escopo

- Prova formal é cara em tempo de iteração e em código: o opt-in exige evidência no `MODULE.md`
  e ADR no mesmo diff. Sem isso, use tipos + `tests/ui` + teste de falha.
- Quando adotado, o `verify` local roda o smoke do módulo
  (`cargo verus verify -p <module>-core`); a prova completa roda no CI. O tempo medido vai para
  `docs/evidence/`.
- Sem a ferramenta no ambiente: o gate opcional reporta `not measured`, nunca verde. Exceção
  registrada em ADR com validade.
- SonarQube exige servidor: é gate de CI/release, não do `verify` local.

## 6. Não fazer

- Adotar Verus por hábito, sem caminho de alta criticidade declarado.
- `verify = true` sem `--no-cheating`.
- `assume`/`admit` fora de trusted, ou `rlimit(infinity)` para calar timeout.
- Provar só o modelo e chamar isso de garantia do código.
- Provar só o caminho feliz e chamar de garantia.
- Token do Sonar no repositório, no log ou no `sonar-project.properties`.
- Declarar quality gate verde sem análise executada.
