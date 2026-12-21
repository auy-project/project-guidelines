# 15 — Caso de referência: `router-auy`

**Status: padrão de forma. Extraído de `router-auy` 0.2.0; não substitui o `MODULE.md` do crate nem
[`09-ergonomia`](09-ergonomia.md), que continua com peso máximo.**

`router-auy` 0.2.0 consolidou uma superfície em que o caminho correto é curto, declarado e fechado:
uma macro por operação, um contexto por requisição, configuração antes do fechamento do manifesto,
entrada e saída tipadas e uma entrega explícita. Este documento mapeia essa forma, as decisões que a
sustentam e o que dela é exportável para os outros crates. É aplicação de E1–E16, não um novo gate.

## 1. Mapa da superfície nova

| Camada | Forma em 0.2.0 | O que saiu | Regra |
|---|---|---|---|
| Entrada | `#[app]` sobre uma função construtora; `scope!` monta o registry | `Routes::new`, segundo inicializador | E1: uma porta |
| Declaração | `#[route(METHOD, PATH, OP, ...)]`, um atributo por operação | `get_route!`, `route!`, `params!`, `mount`, `mount_raw` | E2: uma forma |
| Sintaxe de path | literais e `:name`/`{name}`; conversão para `matchit` na macro | opcionais, regex, catch-all, `?`, `#`, captura duplicada | E5: erro em compile time |
| Contexto | `Ctx<R>` como único argumento do handler | N extractors, `parts_mut` | E7: um contexto |
| Entrada declarada | `body = T`, `query = Q`, decodificados uma vez antes do handler | parse manual no handler | E4/E11: tipo faz o trabalho |
| Saída declarada | `output = T`, projetado por `Project` | DTO devolvido sem projeção | E2/E11: uma saída |
| Configuração | `with: [...]` dentro de `scope!`, antes de qualquer `mount` | configuração depois do mount | E6: erro nomeado |
| Middleware | `#[middleware]`; global em `#[app]`, por rota em `#[route]`; path qualificado preservado | ordem de registro como autoridade | E8/E15 |
| Fechamento | `finish()` chamado por `#[app]`, uma vez | validação espalhada | E6 |
| Entrega | `App: Service<Request>` e `App::serve` | `into_axum` como caminho comum | E9: fuga única |
| Erro | `RouteError` na biblioteca; envelope HTTP com `code`, `message`, `retryable?` | `reproduce`, hint de boot e path cru no HTTP | E5: erro operável e redigido |

Menor programa correto, 11 linhas não vazias e 1 import:

```rust
use router_auy::prelude::*;

#[route(GET, "/busca", "site.search", auth = public)]
#[derive(Deserialize)]
struct Search;

async fn search(_: Ctx<Search>) -> RouteResult {
    Ok(axum::response::Response::new(axum::body::Body::empty()))
}

#[app]
fn app() -> Result<App, RouteError> {
    scope! { state: (), routes: [Search] }
}
```

O arquivo `examples/minimal.rs` adiciona `main` e o `#[tokio::main]`: 14 linhas não vazias,
incluindo o comentário de crate. O caso completo cresce por composição do mesmo `scope!`, não por
uma API "advanced" paralela.

## 2. Decisões que sustentam a ergonomia

| Decisão | Superfície resultante | Consequência para o usuário |
|---|---|---|
| [ADR 0004](../../router-auy/docs/adr/0004-superficie-v2-atributos.md) — superfície só de macros | `#[route]`, `#[middleware]`, `#[app]`, `scope!`; defaults fechados | Não existe modo legado nem atalho que decida autoridade; `auth = public` é explícito |
| [ADR 0005](../../router-auy/docs/adr/0005-sintaxe-path-e-query-repetida.md) — path canônico e query repetida | `:id` vira `{id}` em compile time; `ctx.queries(name)` devolve todos os valores | Não há DSL de path próprio nem parsing manual da URI |
| [ADR 0006](../../router-auy/docs/adr/0006-hardening-das-referencias-externas.md) — hardening | origem fail-closed, bearer não é autoridade, middleware sob orçamento, `Vary` no ETag, envelope redigido, `413`/`415`, nonce redacted | O atalho curto continua seguro; o perigo exige mais palavras, nunca menos |
| [ADR 0007](../../router-auy/docs/adr/0007-validacao-declarativa-de-entrada-e-saida.md) — entrada e saída declaradas | `body`/`query`/`output` no atributo; `Ctx::decoded_*`, `extension`, `Project` | Validação e projeção acontecem uma vez, antes do efeito e da resposta |

`RouteSpec::Query` é type associado obrigatório porque associated type defaults não são estáveis no
Rust 1.100. A macro preenche o tipo; implementações manuais declaram `type Query = ();`. Essa é uma
decisão de compilação, não uma segunda convenção de uso.

## 3. Mapa de legibilidade

- **Nomes literais.** METHOD, `OP` em `module.operation`, `with_*`, `route`, `middleware`, `app`,
  `scope`. O handler é inferido do último segmento de `OP` quando não declarado; não há abreviação
  que precise de glossário.
- **Erro que ensina.** A macro lista opções válidas quando recebe argumento ou path desconhecido; a
  fixture `tests/ui/unsupported_path_syntax_is_rejected.rs` trava a mensagem. Erro de runtime não
  ecoa path cru nem diagnóstico de boot.
- **Dossiê sem duplicação.** `MODULE.md` é a fonte; `README.md` é porta de 59 linhas; `USAGE.md` é
  o guia; `SKILL.md` e `llms*.txt` são material para agente; `CHANGELOG.md` registra a versão em
  ordem SemVer. `docs/usage/README.md` aponta para o guia em vez de repeti-lo.
- **Um idioma por documento.** Normativo em pt-BR; `SKILL.md` em inglês; links relativos dentro do
  repositório. Nenhum derivado é editado à mão como contrato.
- **Contagem observável.** 11 linhas e 1 import no exemplo do README; 14 linhas no exemplo
  executável; `cargo test -p router-auy --all-features --test ui` cobre o caminho errado; cinco
  testes em `tests/hardening.rs` cobrem composição, extensões, saída e ordem de middleware.

## 4. Mapa de ergonomia

Ator: integrador Rust. Tarefa: expor uma operação HTTP com política fechada. Superfície: atributos,
`scope!`, `Ctx<R>` e `verify.sh`. Meios: rustdoc, README, `USAGE.md`, `SKILL.md`, `llms*.txt`, CLI e
saída textual de erro. Custo: linhas, imports, decisões obrigatórias, tentativas de recuperação.
Resultado: app compilado, registry validado uma vez e gates observáveis.

| Dimensão | Observado | Instrumento |
|---|---|---|
| Linhas do menor programa | 11 não vazias no README | contagem sobre o exemplo |
| Imports do menor programa | 1 (`prelude`) | contagem sobre o exemplo |
| Decisões obrigatórias antes de funcionar | 1 (`state`) | revisão de API |
| Formas de declarar a mesma operação | 1 | revisão de API; ADR 0004 |
| Turbofish no caso comum | 0 | exemplo compilado |
| Passos para corrigir path inválido | mensagem + opções válidas | fixture UI |
| Caminho inseguro | mais longo: `auth`, `effect`, CSRF e origem explícitos | defaults em `RouteSpec` |
| Verificação | 41 gates, 21 `pass`, 0 falhas, 20 `not_run` | `./tools/verify.sh` |
| Overhead medido | 2.077 ns/req contra 515 ns/req de axum puro | `benches/overhead.rs`, `docs/evidence/` |

Estado de evidência: E1 para automação (exemplo, UI, testes e verificação); `not_verified` para
amostragem humana de descoberta, com dono `auy-router` e próximo comando "integrador sem contexto
escreve o hello world usando só rustdoc". Não há gate `ergonomics.*`: o que passa é a forma
declarada, não a experiência de todas as pessoas.

## 5. Padrões exportáveis para o workspace

Estes são os elementos que devem inspirar os outros crates. São formulações de E1–E16, não novos
gates e não cópia de tipos do `axum`.

|ID|Padrão|Formulação reutilizável|Anti-padrão|
|---|---|---|---|
|R1|Uma declaração por operação|Um atributo/macro nomeia METHOD, alvo e operação; o registro é derivado dele|Duas macros ou `mount` manual para a mesma operação|
|R2|Nomes literais|O que é comum aparece no código: verbo, alvo, efeito, autenticidade|Atalho que infere destino ou autoridade|
|R3|Sintaxe fechada|O que não é suportado falha em compile time com opções válidas|Parser permissivo que aceita e depois ignora|
|R4|Um contexto por operação|`Ctx<R>` concentra leitura tipada; extractor paralelo é segunda verdade|Handler com N parâmetros|
|R5|Configuração antes do fechamento|`with:` ou equivalente roda antes do `finish`; depois é erro nomeado|Configuração silenciosamente descartada|
|R6|Entrada e saída declaradas|Tipos no contrato; validação e projeção no caminho único|Parse no handler e DTO sem projeção|
|R7|Default seguro|O curto é seguro; consequente exige mais palavras|`public` implícito ou CSRF por ordem de middleware|
|R8|Fuga única e nomeada|`serve`/`Service` ou equivalente, documentado; sem `_raw` como hábito|`into_*` no caminho comum|
|R9|Erro operável e redigido|Código estável, opções quando houver escolha, sem diagnóstico interno no envelope comum|Erro que ecoa path, segredo ou comando de teste|
|R10|Dossiê alinhado|`MODULE.md` vence; README, USAGE, SKILL, `llms*` e CHANGELOG descrevem a superfície atual|Documentação de versão antiga convivendo com a nova|
|R11|Medição antes de afirmação|Exemplo, fixture, contagem e evidência com dono; `not_run` impresso|"É intuitivo" sem instrumento|
|R12|Fuga de segurança nomeada|Presets seguros por default; `unsafe-inline` e origem de terceiro só por declaração na rota|Relaxar a política global ou esconder a exceção em código de handler|

## 6. Como adotar em outro crate

1. Declare no `MODULE.md` a entrada, o contexto e a entrega; se houver fuga, nomeie-a.
2. Substitua a segunda forma de declaração pela macro/atributo no mesmo diff. Crate já publicado
   segue a janela de depreciação de [`11-publicacao-semver`](11-publicacao-semver.md); alias sem
   prazo é dívida.
3. Feche a sintaxe de entrada: o que não é suportado vira fixture `tests/ui` com `.stderr` revisado.
4. Declare entrada e saída no contrato e valide antes do efeito; não crie parse paralelo no handler.
5. Atualize README, USAGE, SKILL, `llms*.txt` e CHANGELOG no mesmo diff da API.
6. Rode `verify.sh`, incluindo o gate `size.file_length` ([16](16-limite-de-500-linhas.md));
   meça o exemplo e registre o que não foi medido com dono e próximo comando.

Em tensão, [`09-ergonomia`](09-ergonomia.md) decide; este documento mostra como ela foi aplicada.

## 7. Não fazer

- Não copiar tipos do `axum` para outro crate: copie a forma, não o framework.
- Não transformar a macro em mágica que esconde o registry: toda operação deve ser auditável.
- Não usar `into_axum`, `_raw`, `_inner` ou `merge` manual como caminho comum.
- Não declarar boa ergonomia sem exemplo compilado, fixture de erro e contagem.
- Não editar `llms*.txt` como se fosse contrato; `MODULE.md` e rustdoc vencem.
- Não criar gate `ergonomics.*` para medir opinião; meça forma e registre amostragem humana à parte.

## 8. Verificação

```sh
cd router-auy
./tools/verify.sh
cargo test -p router-auy --all-features --test ui
cargo test -p router-auy --all-features --test hardening
cargo bench -p router-auy --bench overhead --locked -- 3000
```

O que foi medido e o que ficou `not_run` está em `router-auy/docs/evidence/README.md`.
