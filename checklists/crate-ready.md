# Checklist de prontidão de um crate

Marque só o que foi observado. Camada de adoção: C1 / C2 / C3 (default C3) · maturidade: L0–L4 · evidência de produto: E0–E4 (circule).

## Base declarada

- [ ] `MODULE.md` com `id`, `token`, `name`, `owner`, `summary`, `public`, `data`, `commands`,
      `read_first`, `invariants`.
- [ ] `owner` e `token` únicos; sigla expandida na primeira menção.
- [ ] Contrato público nomeado em `public.contracts`.
- [ ] Invariantes com `id`, `rule` e `test` (ou justificativa de prova documental).
- [ ] "Como mudar" e "Não fazer" no corpo.
- [ ] `adoption` e `waivers` válidos no front matter (waiver com dono, validade e risco residual).

## Estruturado

- [ ] Árvore da raiz conforme `docs/07-estrutura.md`.
- [ ] `rust-toolchain.toml`, `rustfmt.toml`, `clippy.toml`, `deny.toml` presentes.
- [ ] `[workspace.lints]` igual ao canônico; cada membro com `[lints] workspace = true`.
- [ ] `rust-version` (MSRV) declarada e igual ao `msrv` do clippy.
- [ ] `docs/` canônico (`README`, `design`, `adr`, `ref`, `usage`, `ops`, `evidence`).
- [ ] `README.md` ≤ 60 linhas, sem duplicar `MODULE.md`.
- [ ] Derivados com marcador `@generated … do not edit`.
- [ ] `Cargo.lock` commitado; `target/` ignorado.
- [ ] `.gitattributes` com LF global; `.cargo/config.toml` com `min-publish-age`; `_typos.toml`.

## Verificado

- [ ] Base vermelha corrigida antes de mudar comportamento.
- [ ] `cargo fmt --all --check`.
- [ ] `cargo clippy --all-targets --all-features -- -D warnings`.
- [ ] `cargo clippy --all-targets --no-default-features -- -D warnings`.
- [ ] `cargo doc --no-deps --all-features` com `RUSTDOCFLAGS="-D warnings"`.
- [ ] `cargo deny check`; nenhum advisory ignorado sem ADR.
- [ ] `cargo machete`.
- [ ] `cargo test --all-features`; `cargo test --no-default-features`.
- [ ] `cargo hack check --each-feature` (quando 2+ features).
- [ ] `tests/ui` com cabeçalho de invariante, `.stderr` revisado, `ui-pass` para o que compila.
- [ ] Golden com sidecar de oito chaves; `gen --check` verde.
- [ ] Nenhum `#[ignore]` sem dono, motivo e expiração.
- [ ] `verify --strict` verde duas vezes seguidas, mesmo golden.
- [ ] Cada gate novo passou pelo teste de remoção.
- [ ] Gate `size.file_length` verde (500 linhas por arquivo editável; gerados e lockfiles isentos — [16](../docs/16-limite-de-500-linhas.md)).
- [ ] Cache longo com `?v=<prefixo sha256>` e fallback revalidável sem hash ([17](../docs/17-hash-de-invalidacao-para-cache-longo.md)).
- [ ] Gate `doc.typos` verde.
- [ ] Miri smoke onde há `unsafe`; fuzz smoke nos parsers.
- [ ] Crash-injection e stress onde há persistência/concorrência.
- [ ] `ref/divergencias.md` e `ref/matriz-aceitacao.md` atualizados às bordas e verbos.
- [ ] Modelo de erro: `code()` estável, `exit_code()`, `retryable()`, I/O com path, `warnings[]`.
- [ ] `repo verify --self-test` verde: o `bad` falha e o `good` passa.
- [ ] Relatório com `claim`/`not_proven`, `not_run` impresso e nenhum waiver contado como verde.

## Provado

- [ ] Todo crate no grafo publicado tem `version` e existe no crates.io antes do dependente.
- [ ] Identidade crates.io completa (`description`, `license`, `repository`, `readme`, `keywords`,
      `categories`, `rust-version`); `publish = ["crates-io"]`.
- [ ] `cargo semver-checks` contra o baseline publicado; quebra só em MAJOR.
- [ ] `cargo package --list`, `cargo package` e `cargo publish --dry-run --locked` verdes.
- [ ] `docs.rs` metadata (`all-features`, `docsrs` cfg).
- [ ] `CHANGELOG.md` com a versão; tag `vX.Y.Z` no commit publicado; owners de time.
- [ ] Se o módulo declarou Verus opcional para caminho de alta criticidade: `cargo verus verify --no-cheating` e `verusfmt --check` verdes, com escopo e fronteira `trusted` no `MODULE.md`.
- [ ] `sonar-project.properties` versionado; análise no CI com quality gate bloqueante; token em secret.
- [ ] Telemetria: campos na allowlist, redação testada, sem subscriber em biblioteca.
- [ ] Overhead medido e registrado em `docs/evidence/`.
- [ ] Evidência de medição com instrumento, commit e população.
- [ ] O que não foi medido está nomeado (`manual pendente`).
- [ ] Contrato de Fronteira por operação/invariante com testemunha, contraexemplo e teto.
- [ ] Nível E declarado; `evidence.semantic` `pass` no nível ou `not_verified` com dono e próximo comando.
- [ ] Toda função pública usa `auy_trace!(public, "modulo", "op", { ... })`; funções internas com regra ou I/O usam `auy_trace!(internal, ...)` (ou `auy_trace_result!` quando devolve `Result`).
- [ ] `elapsed_ns` vem de `Clock::now_ns()` injetado; nada é lido ou alocado quando DEBUG está desligado.
- [ ] Entrada/saída em DEBUG, `phase=enter|exit`, `outcome`, `error.type` quando aplicável; `skip_all` implícito.
- [ ] A/B, quando existir, é `variant` enumerado no `MODULE.md`; comparação derivada no adapter.
- [ ] Overhead medido em `benches/overhead.rs` (≤1% desligado, ≤3% ligado), registrado em `docs/evidence/`.

## Ergonomia (peso máximo)

- [ ] Uma porta de entrada; nenhum construtor alternativo.
- [ ] Um contexto por operação; nenhum extractor paralelo.
- [ ] Menor exemplo ≤ 12 linhas e ≤ 2 imports; compila e roda.
- [ ] Uma forma de fazer cada coisa; nenhum alias mantido.
- [ ] Default seguro; ação consequente exige mais palavras, nunca menos.
- [ ] Configuração depois do `mount` é rejeitada, não ignorada.
- [ ] `tests/ui` prova o caminho errado; a mensagem ensina e lista opções.
- [ ] Fuga explícita única, documentada.
- [ ] Revisão de API (12 perguntas de `docs/09-ergonomia.md` §6) registrada no diff.
- [ ] Declaração por atributo/macro: uma por operação; nenhuma macro ou `mount` paralelo.
- [ ] Sintaxe de entrada fechada: o que não é suportado falha em `tests/ui` e a mensagem lista opções.
- [ ] Um `Ctx`/contexto tipado como único argumento; leitura de corpo/query/entrada pelo mesmo tipo.
- [ ] Default seguro; autorização, efeito e origem só mudam por declaração explícita.
- [ ] Erro de runtime não expõe segredo, comando interno nem caminho cru no envelope comum.
- [ ] Dossiê (`README`, `USAGE`, `SKILL`, `llms*`, `CHANGELOG`) descreve a superfície publicada.

## Não pode

- [ ] `#[allow]` sem `reason`.
- [ ] `#[instrument]` sem `skip_all`.
- [ ] Front matter fora de `MODULE.md`.
- [ ] Pasta técnica global sem gatilho, comando e ADR.
- [ ] Segredo, PII, caminho absoluto ou timestamp em golden/`ctx`/doc.
- [ ] Gate que não muda nada ao ser desligado.
