# 14 — Conformidade com o MAIA

**Status: contrato.** Base: `MAIA-manifest` no estado de 2026-12-18, já renomeado de AIOA para
MAIA. O nome AIOA não é autoridade; onde aparece em histórico, leia MAIA.

## 1. Autoridade e fronteira

A ordem continua a do [README](../README.md): `MAIA-manifest/manifesto/` decide a intenção;
`specs/` fixa a forma executável; `guideline/` aconselha. Este corpus não reescreve o MAIA: ele
acrescenta o que é do Rust e do crate publicável (toolchain, lints, Cargo, crates.io, Verus opcional,
SonarQube, Miri, perfis) e referencia o resto.

Regra de manutenção: nenhuma regra do MAIA é copiada com texto próprio para outro documento deste
corpus. Quando o MAIA muda, este documento é revisto no mesmo diff; quando os dois divergem, o MAIA
vence.

## 2. Dois planos de verificação

O corpus opera dois planos que não competem:

|Plano|Sinal|Fonte|
|---|---|---|
|Módulo (MAIA)|`repo verify module=X --strict`|MAIA 04, 19 e 20; forma em `specs/`|
|Crate (Rust)|`tools/verify.sh`, `run.sh verify`, `repo` do crate|Este corpus, [02](02-verificacao.md)|

O encontro é o `MODULE.md` → `commands.verify`: o `repo` do módulo chama o runner do crate. Os
números não se comparam: o MAIA tem 14 gates de base (até 18 com condicionais); este corpus tem os
gates de ferramenta do crate. O catálogo do MAIA não é reproduzido aqui.

## 3. Três escadas

Adoção, maturidade e evidência respondem perguntas diferentes (MAIA 16 §1; tabelas completas em
[08](08-adocao.md) §1):

|Escada|Pergunta|Valores|
|---|---|---|
|Adoção|Quanto rigor agora?|C1 `core` · C2 `system` · C3 `critical`|
|Maturidade|Onde o módulo está hoje?|L0–L4|
|Evidência|O que posso afirmar sobre uso real?|E0–E4|

Substituem a antiga tabela local de níveis, que colidia de nome com as fases do MAIA.

## 4. Confronto por documento do MAIA

Veredito: **incorpora** (regra já existe), **condiciona** (existe adaptada ao Rust/crate),
**delega** (o MAIA é a fonte; aqui só se referencia), **não se aplica**.

|MAIA|O que exige|Neste corpus|Veredito|
|---|---|---|---|
|00 resumo|Ótimo em quatro operandos, oito propriedades, orçamentos, critério de pronto|[00](00-principios.md) §7, [02](02-verificacao.md) §1, [13](13-otimizacao-determinismo-e-garantia.md)|incorpora|
|01 manifesto|Tokens por decisão correta, três custos, quatro diferenças humano/agente, oito perguntas, paralelismo por módulo|[07](07-estrutura.md) §6, [09](09-ergonomia.md), [02](02-verificacao.md)|incorpora|
|02 princípios|Doze princípios, classes A/B/C, conversão em quatro passos, seis perguntas, exceção de recursos de uso|[00](00-principios.md) §8, [02](02-verificacao.md) §6, [09](09-ergonomia.md)|condiciona (sem classes A/B/C)|
|03 modelo de módulo|Quatro papéis, layout plano, limiares de pasta, matriz de dependências, costuras, dados, root, extração|[07](07-estrutura.md)|condiciona|
|04 contrato e CLI|`MODULE.md`, `adoption`, waivers, Contrato de Fronteira, envelope, exits, golden/sidecar, gates|[07](07-estrutura.md) §4, [06](06-superficie-publica.md), [02](02-verificacao.md), [03](03-testes.md)|condiciona|
|05 ciclo de decisão|Estados, três perguntas, ADR ligada ao diff, receitas, fases, template de gate|[00](00-principios.md), [02](02-verificacao.md), [08](08-adocao.md)|incorpora|
|06 universalidade|Quatro camadas, duas propriedades, `SemanticNode`, projeções, caminho gerado, amostragem|[06](06-superficie-publica.md) §4, [03](03-testes.md) §6.1|condiciona|
|07 confiança|Três fronteiras, autenticação utilizável, `secrets.absent`, plano adversarial|[06](06-superficie-publica.md), [05](05-observabilidade.md), [02](02-verificacao.md)|condiciona|
|08 comparação|Vereditos com gatilho, custo, mecanismo e contraexemplo|Método deste §4|incorpora o método|
|09–14 padrões|Criação, estrutura, comportamento, AST, despacho, implementação|Fonte é o MAIA; aqui fica só o que é Rust (erro, portas, golden)|delega|
|15 medição|Sinais componentes e anti-métricas|[13](13-otimizacao-determinismo-e-garantia.md) §3, [02](02-verificacao.md) §4|condiciona|
|16 adoção|C1–C3, L0–L4, E0–E4, decisões condicionais|[08](08-adocao.md) §1|condiciona|
|17 glossário|Vocabulário canônico|Sem glossário local; usa o do MAIA|delega|
|18 decisões|D01–D22 com gatilho e comando de prova|ADR por crate|delega|
|19 gates|Anatomia, waivers, auto-teste, independência, canário|[02](02-verificacao.md) §2.1, §2.3|incorpora|
|20 CLI|Matriz verbo × canal × envelope × erro × exit|[02](02-verificacao.md) §3|condiciona|
|21 medição do agente|Protocolo de tokens por decisão correta|Fora do escopo por crate; evidência citada quando existir|delega|
|22 produto|Contrato de interface, ônus da adaptação, E0–E4|[06](06-superficie-publica.md) §4, [03](03-testes.md) §6.1|condiciona|
|23 segurança operacional|Ameaça → fronteira → mecanismo → erro|[06](06-superficie-publica.md), [05](05-observabilidade.md)|condiciona|
|24 memória e handoff|Handoff derivado e byte-estável; memória condicional com proposta→aceite|[04](04-documentacao.md) §8|incorpora|
|25 limites e verificação humana|O que não é provado e quem verifica|[00](00-principios.md) §10, [02](02-verificacao.md) §7|incorpora|
|26 catálogo histórico|Rastreabilidade sem efeito em `verify`|Nenhum id histórico entra em gate|delega|
|27 o que é um gate|Definição formal, anatomia de 13 campos, veredito, anti-Goodhart, governança, implementação Rust|[02](02-verificacao.md) §2.1, §2.3|incorpora|
|28 ergonomia|Ator, tarefa, superfície, meios, custo medido, E0–E4, ônus da adaptação|[09](09-ergonomia.md) §4|condiciona|
|`specs/`|Forma normativa em JSON Schema|Citado por nome; não duplicado|delega|
|`guideline/`|Leitura consultiva, nunca gate|Equivale ao status `Referência` de [00](00-principios.md) §1|condiciona|
|`AGENTS.md`, `SKILL.md`, `llms*.txt`|Instrução operacional e corpus para modelo|`llms*.txt` derivado; `SKILL.md` auxiliar|[00](00-principios.md) §4|condiciona|

## 5. Mapa dos gates de módulo

`repo` é o caminho canônico do módulo. O runner do crate expõe os mesmos verbos (`gen`, `index`,
`ctx`, `test`, `verify`, `run`, `replay`); `run.sh` e `tools/verify.sh` são aliases finos, não uma
segunda interface ([02](02-verificacao.md) §3).

|Gate MAIA|Onde a regra aparece aqui|Estado|
|---|---|---|
|`manifest.valid`|Schema do `MODULE.md` ([07](07-estrutura.md) §4)|regra local; executor no `repo`|
|`token.unique`|Par `(id, token)` único e sigla expandida|regra local|
|`surface.exports`|Gate de mesmo nome ([06](06-superficie-publica.md) §8)|mesma regra|
|`boundary.imports`|Matriz de dependências ([07](07-estrutura.md) §3)|mesma regra|
|`boundary.data`|Propriedade de dados ([07](07-estrutura.md) §3)|mesma regra|
|`test.located`|Teste colocalizado ([03](03-testes.md) §2)|mesma regra|
|`commands.live`|`commands.*` do `MODULE.md` resolvem|regra local|
|`verify.only_gate`|`verify` é o único sinal de pronto ([02](02-verificacao.md) §1)|mesma regra|
|`ctx.always_verifies`|Oito perguntas, ordem e corte ([07](07-estrutura.md) §6)|mesma regra|
|`index.fresh`, `gen.only_path`|Derivados por comando ([04](04-documentacao.md) §6)|mesma regra|
|`determinism.injected`|Portas injetadas ([08](08-adocao.md) §3, `clippy.toml`)|mesma regra|
|`errors.structured`|Envelope de erro ([06](06-superficie-publica.md) §4.1)|mesma regra|
|`dispatch.fail_loud`|Conjunto fechado de operações, sem ação padrão ([06](06-superficie-publica.md))|regra local|
|`secrets.absent`|Redação ([05](05-observabilidade.md) §5); gate condicional em [02](02-verificacao.md)|mesma regra|
|`semantic.contract`, `semantic.exhaustive`, `evidence.semantic`|[06](06-superficie-publica.md) §4, [03](03-testes.md) §6.1|mesma regra, executor no `repo`|

## 6. Delegado e não aplicável

- **Exemplos em cinco linguagens** (Rust, TypeScript, Go, PHP, Java) não se aplicam: o AUY é Rust.
  A prova de portabilidade é do MAIA; aqui o equivalente é a matriz de features e o `--no-default-features`.
- **SemVer, crates.io, docs.rs, yank, owners** são extensão do AUY que o MAIA não normatiza
  ([11](11-publicacao-semver.md)).
- **`medicoes.jsonl` e `run.sh measure`** só existem quando o crate tem runner de medição; números
  de benchmark e cobertura nunca são gate ([02](02-verificacao.md) §4).
- **Licença**: o MAIA é Apache-2.0; os crates AUY são `MIT OR Apache-2.0` (`LICENSE-MIT` +
  `LICENSE-APACHE`). Não há conflito; são repositórios diferentes.

## 7. O que este documento não prova

Prova forma de alinhamento, não que o MAIA foi aplicado em uso real. A verificação de produto no
nível E declarado, a amostragem com pessoas e a decisão sobre efeito consequente continuam humanas
(MAIA 22 §8, 25). Gate verde é observação no teto declarado, não liberação.
