# 06 — Superfície pública

Cada módulo tem **uma** crate de superfície: `<module>-auy`. Ela é o único produto que o consumidor
precisa nomear e o único lugar onde a API é estável. Crate interno existe para ser reexportado, não
para ser dependência do usuário; ainda assim, todo crate alcançado por um publicado também é
publicado, porque o crates.io rejeita dependência `path` sem versão no registry
([11](11-publicacao-semver.md)).

## 1. Papéis de crate

|Sufixo|Papel|Publica|
|---|---|---|
|`<module>-auy`|Superfície: contrato público, reexport, feature projection, docs|Sim|
|`<module>-core`|Regra pura, tipos de contrato, portas|Sim, se no grafo publicado|
|`<module>-macros-core`|Parser, validação, codegen; sem `proc_macro`|Sim, se no grafo publicado|
|`<module>-macros`|`proc-macro` fino sobre `macros-core`|Sim|
|`<module>-axum`|Adaptador HTTP|Sim, se for produto separado|
|`<module>-otel`|Adaptador de telemetria (subscriber/exporter)|Sim, se no grafo publicado|
|`<module>-testkit`|Fixtures e dublês para consumidor|Sim, se no grafo publicado|
|`<module>-repo`|CLI de build/verificação do módulo|Não (ferramenta)|
|`auy`|Guarda-chuva opcional: reexporta superfícies e hospeda o binário|Só com ADR|

`publish = false` só vale para crate fora do grafo de produto (fuzz, bench, ferramenta): todo `path`
de crate publicado tem `version` e existe no crates.io antes dele.

Direção de dependência: `macros → macros-core → (nada)`; `core → contrato próprio`;
`auy (superfície) → core, macros`; `adapters → surface`; `root/binário → todos`. Nenhum crate de
regra depende de framework.

Exceção adotada em `router-auy`: parser e codegen vivem em `<module>-macros` como módulo privado; o grafo publicado é `<module>-macros` → `<module>-auy` e o consumidor declara só a superfície.

## 2. O que a superfície contém

Pode:

- `pub use` de itens do contrato que estão em `MODULE.md` → `public.contracts`;
- `prelude` opcional, explícito e documentado;
- type aliases, reexport de trait selada, `doc(hidden) __private` para expansão de macro;
- feature projection (`otel`, `axum-adapter`, `serve`, `audit`);
- documentação de crate e de API;
- `#[cfg(feature)]` que só escolhe reexport, nunca lógica.

Não pode:

- regra de negócio, parser, I/O, relógio, env, rede;
- tipo novo paralelo ao do núcleo (segunda verdade);
- `pub mod internal` que exponha implementação;
- dependência pesada que o núcleo não precisa, fora de feature;
- `From<String>` para tipo de confiança, `Deref` que fura invariante, `Into` que relaxa validação.

Se a superfície precisou de lógica, a lógica pertence ao núcleo e é reexportada.

## 3. Forma do `lib.rs`

```rust
//! O que este contrato garante, em uma frase.
//!
//! O que **não** faz: I/O, relógio, ambiente, autoridade.
//!
//! ```
//! use <module>_auy::...;
//! ```
#![no_std] // quando o módulo permite; senão remova com justificativa no MODULE.md
#![forbid(unsafe_code)]
#![deny(missing_docs, unreachable_pub)]
#![cfg_attr(docsrs, feature(doc_cfg))]

extern crate alloc;

mod contract;
pub use contract::{...};

#[doc(hidden)]
pub mod __private;
```

Regras:

- `#![forbid(unsafe_code)]` na superfície e na biblioteca.
- `missing_docs` e `unreachable_pub` são `deny` na superfície (no workspace são `warn`); item
  público é item de contrato.
- `__private` só para expansão de macro, documentado como não-superfície.
- `no_std` quando o módulo permite; `alloc` explicitado; `std` só em adaptador.

## 4. Desenho de API

A regra de maior peso é [`09-ergonomia`](09-ergonomia.md): **o caminho correto é o mais curto**.
Consequências nesta camada:

- uma porta de entrada e um contexto por operação; sem construtor ou extractor paralelo;
- default seguro; ação consequente (autorização, efeito, confirmação) exige mais palavras;
- uma forma suportada de fazer cada coisa; API nova substitui a antiga pela janela de depreciação
  ([11 §3](11-publicacao-semver.md)), sem alias permanente;
- o menor exemplo cabe em ≤ 12 linhas e ≤ 2 imports, sem turbofish obrigatório;
- a entrega é nomeada e única (`serve`/`Service` ou equivalente) e documentada como fuga explícita;
- Tipo de confiança é opaco e só nasce de construtor validado (`Href`, `Markup`, `TrustedMarkup`).
- Newtype em vez de `String`/`&str` em posição de confiança.
- Trait pública é selada quando a implementação externa quebra invariante.
- Enum e struct que podem crescer são `#[non_exhaustive]`.
- Método construtor retorna `Result`, nunca panic; builder é `#[must_use]`.
- Sem `unwrap`/`expect`/`panic`/indexação no caminho público.
- Erro público é tipo do crate, `#[non_exhaustive]`, com `source` quando há causa; não `Box<dyn Error>`
  na fronteira.
- Ferramenta/CLI usa o envelope `{code, message, reproduce, hint?, retryable?}`; biblioteca usa
  `thiserror` com variantes nomeadas.
- `Display`/`Debug` não vazam segredo; `Debug` de tipo sensível é manual.
- Sem estado global mutável, sem `lazy_static` de configuração, sem I/O escondido em construtor.
- Genérico só quando o chamador escolhe; `dyn` só quando a escolha é de runtime. Documente o custo.
- `async` só na porta de I/O do adaptador; núcleo puro é síncrono.
- `#[must_use]` em tudo que é valor e não efeito.
- API nova entra com exemplo de doc que compila e teste de integração.
- Regra pura com Verus opcional: quando adotado, `View`/spec entra no contrato e no `docs/ref/api.txt`;
  a API pública evita `requires` (type invariant encapsula bem-formação). Detalhe em
  [`12-verificacao-formal-e-qualidade.md`](12-verificacao-formal-e-qualidade.md).

Exemplo aplicado: [`15-caso-router-auy`](15-caso-router-auy.md) mostra a declaração por atributo, a sintaxe fechada e a entrega sem `into_*`.


### 4.1 Modelo de erro

Erro é valor, não texto:

- Um `enum Error` público, `#[non_exhaustive]`, `Send + Sync + 'static`, com `source` encadeado
  (`thiserror`); nunca `Box<dyn Error>` na API.
- `ErrorKind::code()` é o contrato de máquina (nunca traduzido); `exit_code()` mapeia para o
  processo; `retryable()` é verdadeiro só para timeout.
- Todo erro de I/O carrega o caminho (`Error::io(path, source)`); erro sem contexto é defeito de
  revisão.
- Poison de lock se resolve com `PoisonError::into_inner` + aviso, nunca `expect("poisoned")`.
- Canal opcional que falha retorna resultado parcial + `warnings[]`; `strict` promove aviso a erro.
- EPIPE encerra com `0`; `101` é reservado a panic.
- Exit canônico: `2` inválido · `3` não encontrado · `4` conflito · `5` io · `6` timeout ·
  `7` config · `8` schema · `70` interno. Código novo (ex.: `9`) exige linha no `MODULE.md`.
- Códigos nomeados do protocolo MAIA, quando houver `repo`: `unmatched.operation` (`2`),
  `policy.mismatch` (`4`), `ast.signature` (`8`), `ast.version` (`8`). O exit continua o canônico.

### 4.2 Contrato de Fronteira

Cada operação pública e cada invariante nomeada tem um Contrato de Fronteira, cuja forma normativa
é `boundary-contract/1` (MAIA `specs/boundary-contract.schema.json`):

|Camada|Campos|Regra|
|---|---|---|
|Identidade|`id`, `claim`, `relations[]`|Token grep-friendly e asserção atômica normalizada; relação explícita (`extends`, `contradicts`, `replaces`, `same_as`)|
|Forma|`form.input`, `form.output`, `form.deps[]`|Tipos de entrada e saída (incluindo erro e ausência) e dependências injetadas|
|Limites|`requires[]`, `ensures[]`, `rejects[]`, `invariants[]`|Obrigação do chamador, garantia do implementador, recusa nomeada com `effect: none`|
|Evidência|`witness`, `counterexample`, `counterexample_kind`|Um caso que passa e um que deve falhar; `compile_fail` quando o tipo impede o caso errado|
|Julgamento|`oracle`, `oracle_ref`, `ceiling`, `adr`, `revalidate_at`|Quem julga (`derived`, `expert`, `requester`), o que não prova e quando reabre|

`claim` é normalizada (NFC, trim, colapso de espaço) antes de comparar; duplicata semântica é
recusada, não renomeada. O `id` aparece no contrato, no caso de uso, no teste, no erro e no ADR.
Afirmação acima do teto do oráculo fica `not_verified`, nunca verde.

### 4.3 `SemanticNode`

Todo nó com significado no contrato é `SemanticNode`, com `id`, `name`, `nature`, `value`, `lang`,
`status?` e `alternative?`. `nature` e `status` são enums fechados de fonte única no MAIA 06 §3;
mídia com faixas registra uma alternativa por faixa. `semantic` é a projeção-base; `json`,
`summary`, `trace`, `visual`, `voice` e `cli` derivam dela, e telemetria deriva da trilha selada.
`kind` novo sem projetor falha `semantic.exhaustive`. Não existe projeção `a11y` nem campo
`a11y.capabilities`: estado nunca é só cor, ícone ou posição.

### 4.4 Autenticação utilizável

Autenticação é contrato de produto, não relatório de conformidade:

- aceite `paste` e `autofill`, ao menos 64 caracteres, espaços e Unicode, sem truncar; sem composição
  obrigatória e sem rotação arbitrária; recusa só por blocklist com motivo nomeado;
- ao menos dez tentativas, com motivo, tentativas restantes e prazo no erro e no `SemanticNode`;
- OTP com prazo explícito e aviso cerca de dois minutos antes; ao menos dois meios de autenticação,
  sem pergunta secreta (KBA); biometria nunca é fator único e SMS nunca é canal único;
- associação de novo meio notifica canal independente; logoff sempre disponível; consentimento não
  condiciona o serviço e cancelar é tão fácil quanto assinar;
- erro de acesso carrega `lang`, motivo, prazo, tentativas restantes e próxima ação no mesmo nó.

## 5. Features

- Nome por capacidade (`serve`, `axum-adapter`, `otel`, `audit`), nunca por crate interno.
- Aditivas: ligar feature não remove item nem muda comportamento existente; combinação compila.
- `default` é a experiência principal do produto; `--no-default-features` compila o núcleo puro e é
  testado.
- Feature não puxa dependência opcional sem `dep:`.
- `docs.rs` compila `all-features`.
- Matriz verificada por `cargo hack --each-feature`; powerset só quando a interação é o risco.
- Remover feature é quebra de contrato: ciclo de depreciação.

## 6. Semver e compatibilidade

- SemVer 2.0 é a política única; a tabela de incremento, o ciclo de depreciação e o yank estão em
  [`11-publicacao-semver.md`](11-publicacao-semver.md).
- A versão é por crate publicado, não por workspace: cada crate do grafo tem ciclo e compatibilidade
  próprios.
- `cargo semver-checks` contra a última versão publicada é gate; sem baseline, a primeira
  publicação é o baseline, não uma desculpa.
- Snapshot de API em `docs/ref/api.txt` (derivado de `cargo public-api`): diff revisado, nunca
  aceito cegamente.
- Depreciação anuncia em um MINOR e remove no próximo MAJOR; em `0.y`, no próximo `0.(y+1)`.
- Mudança de comportamento observável é changelog e pode ser MAJOR mesmo sem mudança de tipo.

## 7. Publicação

Todo crate no grafo publicado carrega a identidade completa do crates.io; o detalhe está em
[`11-publicacao-semver.md`](11-publicacao-semver.md) §5. O mínimo:

```toml
[package]
name = "<module>-auy"
description = "<uma frase do contrato>"
version.workspace = true
edition.workspace = true
rust-version.workspace = true
license.workspace = true
repository.workspace = true
readme.workspace = true
keywords.workspace = true
categories.workspace = true
publish.workspace = true        # ["crates-io"]

[package.metadata.docs.rs]
all-features = true
rustdoc-args = ["--cfg", "docsrs"]
```

Checklist antes de publicar: `cargo package --list` mostra só o necessário; README e licença
incluídos; `cargo package` compila o tarball; `cargo publish --dry-run --locked` verde; versão igual
à do workspace; toda dependência `path` tem `version` e está publicada; `docs/ref/api.txt`
atualizado; changelog com termos do usuário; tag `vX.Y.Z` no commit publicado.

## 7.1 Guarda-chuva `auy`

Opcional e só com ADR: reexporta superfícies e pode hospedar o binário `auy`/`repo`. Não define
contrato novo nem duplica tipo: é composição. Se ele começar a ter regra, a regra pertence ao módulo
dono.

## 8. Gate `surface.exports`

O conjunto de itens públicos da superfície é exatamente `MODULE.md` → `public.contracts` (mais
`prelude` e `__private` declarados). Item público fora do manifesto é falha; item do manifesto que
não existe é falha. O gate compara a lista derivada (`cargo public-api`) com a declarada.

## 9. Não fazer

- Não exponha crate interno como dependência direta do usuário.
- Não crie segundo tipo para o mesmo conceito na superfície.
- Não relaxe invariante para facilitar exemplo.
- Não publique feature que só existe para teste.
- Não publique crate sem `rust-version`, licença e README.
- Não prometa estabilidade de item `doc(hidden)`.
