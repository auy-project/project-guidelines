---
id: <módulo>
token: <token>
name: <Nome humano>
owner: <dono>
summary: <uma frase: o que o módulo garante>
adoption: critical     # C3: default do AUY; rebaixar exige ADR ligada ao diff
# waivers: []           # {gate, owner, reason, expires, residual, next}
public:
  contracts: []
  events: []
data:
  tables: []
  migrations: []
commands:
  test: <comando>
  verify: <comando --strict>
  context: <comando ctx --brief>
  generate: <comando gen --check, quando houver derivado>
read_first: [MODULE.md, README.md, docs/README.md]
# Cada invariante: {id, rule, test, oracle: derived|expert|requester, counterexample}
invariants: []
---

# <Nome humano>

> **Estado:** <protótipo | contrato | verificado | publicado>. Camada: <C1–C3>.
> Maturidade: <L0–L4>. Evidência de produto: <E0–E4>.
> O sinal do módulo é `<comando verify>`; evidência de navegador, leitor de tela e contraste
> composto segue `manual`/`pendente`.

## A frase de forma

<O que entra → o que acontece → o que sai. Uma frase, sem adjetivo.>

## Ergonomia

O caminho correto deve ser o mais curto (padrão de maior peso: `project-guidelines/docs/09`).

- Entrada: <tipo único>
- Contexto: <tipo único por operação>
- Fuga explícita: <tipo/função, ou "nenhuma">
- Menor exemplo: <caminho do arquivo>

## Fronteira

|Responsabilidade|Dono|Não faz|
|---|---|---|
| | | |

## Como mudar

- Novo contrato: <onde muda, qual gate prova>.
- Novo evento: <schema, listeners, ordem>.
- Novo gate: preencher sinal, linha de base, erro acionável, população, ADR e teste de remoção.

## Não fazer

- <o que reintroduz segunda verdade, ferramenta aberta ou taxonomia paralela>
