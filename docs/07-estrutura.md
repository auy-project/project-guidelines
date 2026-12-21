# 07 — Estrutura

Um módulo = uma unidade de contexto, trabalho, verificação, paralelismo e propriedade: **um dono, um
token, uma fronteira**. Na prática: um repositório git, um workspace Cargo, um `MODULE.md`, uma
superfície publicável e o grafo publicado que ela exige.

## 1. Árvore da raiz

```text
<module>-auy/
├── .git/
├── AGENTS.md                 # particularidades do crate (blocos ambientais são opcionais)
├── Cargo.toml                # raiz do workspace
├── Cargo.lock                # commitado (reprodutibilidade do gate)
├── MODULE.md                 # contrato: id, token, owner, público, dados, comandos, invariantes
├── README.md                 # porta curta
├── LICENSE / LICENSE-*
├── rust-toolchain.toml
├── rustfmt.toml
├── clippy.toml
├── deny.toml
├── crates/                    # quando há 2+ crates
│   ├── <module>-auy/          # superfície (porta); internos publicam se no grafo
│   ├── <module>-core/
│   ├── <module>-macros-core/
│   ├── <module>-macros/
│   ├── <module>-axum/
│   └── <module>-otel/

Em `router-auy` não há `<module>-macros-core`: parser/codegen vivem em `<module>-macros/src/codegen`.

├── docs/
│   ├── README.md
│   ├── design/
│   ├── adr/
│   ├── ref/
│   ├── usage/
│   ├── ops/
│   └── evidence/
├── examples/
├── benches/
├── fuzz/                      # workspace excluído, nightly
├── spec/                      # tabela normativa de dados (quando existe)
├── golden/
├── tests/                     # só no crate de superfície, com gatilho
├── tools/
└── target/                    # ignorado
```

Regras:

- Módulo de um crate só pode ser o pacote na raiz (sem `crates/`). Com 2+ crates, `crates/` é obrigatório.
- `_ref/` é referência de terceiros: somente leitura, nunca normativa, nunca workspace member.
- `draft/` é rascunho: nunca normativo, nunca `read_first`.
- `spec/` guarda a tabela normativa de dados (elementos, tokens); o código gerado a partir dela é
  derivado.
- `golden/` guarda snapshots normalizados e sidecars; nunca entra em `ctx`.
- `tools/` guarda scripts de build/verificação; é ferramenta, não regra de negócio.
- `target/`, `fuzz/corpus/`, artefato de medição bruta: ignorados.
- `.cargo/config.toml` (supply chain), `.gitattributes` (LF/binário/linguist), `_typos.toml`
  (vocabulário) e `deny.toml` são configuração de repositório, não de módulo: moram na raiz.

## 2. Dentro do crate

```text
crates/<crate>/src/
├── lib.rs              # porta: docs, módulos, reexport
├── contract.rs         # contrato público, portas, DTOs, eventos
├── <verbo>.rs          # um caso de uso por arquivo, nomeado por verbo
├── <verbo>.test.rs     # prova colocalizada, nomeada por comportamento
└── <mundo>.rs          # adaptador: só quando há I/O
```

- Layout plano dentro de `src/`; `src/` é exigência do Rust, não pasta técnica a ser subdividida.
- Papéis são arquivos, não pastas. `api/`, `use-cases/`, `adapters/`, `models/`, `controllers/`,
  `services/`, `utils/` só abrem com gatilho observável, comando que conta e ADR ligada ao diff.
Gatilhos numéricos: `api/` com mais de um arquivo de contrato; `use-cases/` com mais de três casos
de uso; `adapters/` com mais de duas integrações externas ou mais de um store; `tests/` quando o
volume ou o framework exigir. Cada abertura registra o comando que contou.
- Um caso de uso por arquivo; nome do arquivo é o verbo (`issue_invoice.rs`).
- Teste colocalizado com sufixo `.test.rs`; integração em `tests/<contrato>.rs`; UI em `tests/ui/`.
- Sem `mod.rs`; sem `prelude` interno que esconda dependência.
- Arquivo editável ≤ 500 linhas (gate `size.file_length`); população e isenções em [16](16-limite-de-500-linhas.md). Acima disso, separe por responsabilidade em vez de estender o arquivo.

## 3. Matriz de dependências

|Papel|Pode depender de|Não pode depender de|
|---|---|---|
|Contrato|Tipos primitivos, contratos de plataforma|Implementação, framework, I/O, contrato de outro módulo|
|Caso de uso|Contrato, regras puras, portas injetadas|Adaptador, `new`/`resolve`, relógio ou id diretos|
|Regra pura|Nada externo|Qualquer forma de I/O|
|Mundo|Contrato, bibliotecas concretas, infraestrutura|Regra de negócio|
|Entrypoint|Contrato, casos de uso, framework de entrega|Regra de outro módulo|
|Composition root|Tudo, para escolher adaptadores|Ser chamado por caso de uso|
|Outro módulo|Apenas o contrato publicado|Implementação, tabela, evento não publicado|

Orçamento: três costuras por módulo — relógio/id, integração intermodular e no máximo uma adicional.
A terceira exige `seam` com `swap|fake|failure`, dono, gatilho observado e ADR no diff.
Propriedade de dados: cada módulo declara suas tabelas no manifesto e é dono das migrações.
Nenhum outro módulo escreve no schema alheio, por SQL cru ou ORM; leitura entre módulos passa pelo
contrato ou por view publicada. O índice registra tabela → dono, e `boundary.data` verifica SQL e
ORM, não apenas imports.

## 4. `MODULE.md`

Campos obrigatórios: `id`, `token`, `name`, `owner`, `summary`, `public`, `data`, `commands`,
`read_first`, `invariants`. No MAIA, `adoption` (`core|system|critical`) e
`waivers` (`{gate, owner, reason, expires, residual, next}`) são opcionais; todo módulo AUY declara
`adoption: critical` (C3) por padrão, e rebaixar exige ADR ligada ao diff. `owner` ausente é erro de
schema;
`token` é único por par `(id, token)`; sigla é expandida na primeira menção.
Cada invariante é `{id, rule, test, oracle, counterexample}`; `oracle` é `derived`, `expert` ou
`requester`, e diferente de `derived` exige referência opaca. A forma executável do front matter é
o schema do MAIA; template em [`templates/MODULE.md`](../templates/MODULE.md).

Corpo: descrição, "Como mudar", "Não fazer". Metadado duplicado em README/SKILL/llms é derivado; em
conflito, `MODULE.md` vence.

## 5. Nomes

- Repositório e crate: kebab-case com sufixo de papel (`router-auy`, `html-auy-macros-core`).
- Módulo Rust: snake_case curto e sem abreviação obscura.
- Arquivo: verbo ou assunto, sem prefixo numérico no código (numeração é para docs/golden).
- Feature: capacidade em kebab-case (`axum-adapter`, `serve`).
- Operação/token: `snake_case` estável (`issue_invoice`), nunca renomeada sem ADR.

## 6. Contexto e orçamento

O pacote `ctx` de um módulo responde, em até cinco arquivos, as oito perguntas: entrada pública;
operação principal; onde ficam os testes; comando que verifica; de quem depende; por quais meios a
mesma verdade é percebida, operada, compreendida e verificada; quem é excluído nesta camada e qual o
custo de chegar à ação correta; e a fronteira de confiança (dado × autoridade, quem valida o efeito,
proveniência). A ordem é fixa: `MODULE.md`, contrato, caso de uso, teste, regra pura, receita,
comando. O corte declara `included`, `dropped` e `reason` e nunca remove informação necessária a
teclado, leitor de tela, contraste ou escala. A saída termina com `repo verify module=X`. Se não
responde, o módulo não está pronto: corrija contrato e gerador antes de implementar.

`ctx --brief` ≤ 12.288 bytes; `ctx` < 1 s. Arquivo que não ajuda a responder as oito perguntas não
entra em `ctx` por padrão.

## 7. Fora do módulo

- `_NOTES/`: desenho solto do workspace; não normativo.
- `_fire-test/`: evidência de paridade; não contrato.
- `MAIA-manifest/`: filosofia; autoridade máxima.
- `project-guidelines/`: padrões transversais (este repo).
- `_ref/`: código de terceiros para leitura.

Nunca mova trabalho entre repositórios sem pedido explícito.

## 8. Não fazer

- Não crie pasta técnica global sem gatilho, comando e ADR.
- Não duplique contrato em `api/`, `contracts/` e `MODULE.md`.
- Não coloque metadado de módulo em README ou código.
- Não inclua `_ref/`, `draft/` ou `fuzz/` no workspace de build.
- Não commite `target/`, corpus de fuzz ou medição bruta.
- Não crie crate novo sem papel claro na tabela de papéis e sem entrada em `MODULE.md`/workspace.
