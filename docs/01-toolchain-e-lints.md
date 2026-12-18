# 01 — Toolchain, formatação e lints

O compilador é contrato, não sugestão: a versão que compila é a mesma que formata, analisa e roda os
snapshots de erro. Este documento fixa dois números diferentes e o bloco de lints que todo crate
herda.

## 1. Dois números, dois papéis

|Número|Onde vive|Papel|Muda quando|
|---|---|---|---|
|Toolchain pin|`rust-toolchain.toml` → `channel`|Ferramenta de desenvolvimento e de gate|Um diagnóstico de `trybuild`, lint ou API exige; decisão registrada|
|MSRV|`Cargo.toml` → `rust-version`|Contrato de compilação do consumidor|Uma API ou dependência eleva o piso; decisão registrada|
|`msrv` do clippy|`clippy.toml`|Impede sugestão de API acima do contrato|Junto com `rust-version`|

O pin pode ser mais novo que a MSRV (o workspace hoje tem 1.100 pin e 1.92 de MSRV). Nunca o
contrário. Crate que depende de snapshot textual de diagnóstico (por exemplo `trybuild`) pode fixar
a versão exata, inclusive patch, porque o texto do erro é parte do golden.

## 2. `rust-toolchain.toml`

Template em [`templates/rust-toolchain.toml`](../templates/rust-toolchain.toml):

```toml
[toolchain]
channel = "1.100"
components = ["clippy", "rustfmt"]
profile = "minimal"
```

Regras:

- `components` lista só o que um gate usa. Componente opcional entra no crate que o usa, não no
  perfil compartilhado.
- `profile = "minimal"` é o padrão; `targets` só com alvo real de build ou teste.
- Não fixe `channel` em `stable`/`nightly`: versão flutuante muda o resultado do gate sem diff.
- Crate que usa fuzz ou miri declara `nightly` em doc separado do gate padrão; fuzz não roda no
  `verify` estável.

## 3. `rustfmt.toml`

Template em [`templates/rustfmt.toml`](../templates/rustfmt.toml). Só opções estáveis: opção
unstable em toolchain estável é ignorada com aviso, e configurar o que é ignorado dá a falsa
impressão de padrão.

```toml
edition = "2024"
style_edition = "2024"
max_width = 100
tab_spaces = 4
newline_style = "Unix"
hex_literal_case = "Lower"
use_field_init_shorthand = true
use_try_shorthand = true
```

- `hex_literal_case = "Lower"` porque a caixa do literal hex no fonte é a primeira coisa que
  denuncia divergência com o byte emitido.
- `cargo fmt --all --check` é o gate. Não rode `cargo fmt --all` sobre trabalho alheio; formate só o
  que você tocou.
- `cargo fmt` só vê arquivo que pertence a um alvo Cargo. Módulo de `src/` fora do grafo (por
  exemplo, `...test.rs` sem `#[cfg(test)] #[path = "...test.rs"] mod tests;`) não é formatado nem
  checado: quando existir, o gate roda também `rustfmt --check --edition 2024` sobre todo `src/`.

## 4. `clippy.toml` — valores, não níveis

Níveis (`deny`/`warn`) ficam no `Cargo.toml` → `[workspace.lints]`. O `clippy.toml` guarda limiares e
allowlists. Template em [`templates/clippy.toml`](../templates/clippy.toml). Grupos:

- **MSRV**: `msrv` igual a `rust-version`.
- **Contrato de caminho**: `absolute-paths-allowed-crates`, `absolute-paths-max-segments`.
- **Complexidade**: `cognitive-complexity-threshold`, `type-complexity-threshold`,
  `too-many-arguments-threshold`, `excessive-nesting-threshold`, `max-fn-params-bools`,
  `struct-field-name-threshold`.
- **Tamanho**: `enum-variant-size-threshold`, `pass-by-value-size-limit`, `array-size-threshold`,
  `stack-size-threshold`, `future-size-threshold`.
- **Determinismo**: `disallowed-types` (mapas não ordenados cruzando saída) e `disallowed-methods`
  (relógio, ambiente).
- **Vocabulário**: `disallowed-names`, `doc-valid-idents`.
- **Testes**: o template é estrito (`allow-*-in-tests = false`); exceção transitória só por ADR
  com validade ([08](08-adocao.md) §4).

Regras:

- `disallowed-types`/`disallowed-methods` valem no contrato e no caso de uso. Adaptador que
  precisa de relógio ou ambiente real lê a porta correspondente; exceção local exige
  `#[allow(…, reason = "…")]` e teste de determinismo.
- `msrv` é contrato, não pin: com ele o clippy não sugere API mais nova que a MSRV.
- Limiar só muda com medição ou caso concreto no diff; subir limiar para "parar de reclamar" é
  relaxar contrato.

## 5. Bloco canônico de lints

Template único em [`templates/lints.toml`](../templates/lints.toml), copiado para o
`[workspace.lints]` da raiz do workspace. Cada membro declara:

```toml
[lints]
workspace = true
```

Sem essa linha o membro herda o default e o gate vira ficção. `[lints]` não atravessa workspaces:
não existe herança de outro repositório. Por isso a sincronia é verificada por gate `lint.sync`, que
compara o hash do bloco canônico com o de cada raiz e falha listando o diff.

Níveis:

- Grupos `all`, `correctness`, `suspicious`, `style`, `complexity`, `perf` em `deny`;
  `pedantic`, `nursery`, `cargo` em `warn`.
- `rust`: `unsafe_code = "forbid"`, `unused_qualifications`, `unused_lifetimes`,
  `elided_lifetimes_in_paths`, `single_use_lifetimes`, `trivial_casts`, `trivial_numeric_casts`,
  `unsafe_op_in_unsafe_fn`, `let_underscore_drop`, `macro_use_extern_crate`, `meta_variable_misuse`,
  `non_ascii_idents`, `noop_method_call`, `unused_import_braces` em `deny`;
  `missing_docs` e `variant_size_differences` em `warn`; `unreachable_pub` em `warn`.
- `rustdoc`: `broken_intra_doc_links = "deny"`, `unused_footnote_definition = "deny"`.
- Restriction (núcleo e biblioteca): `unwrap_used`, `expect_used`, `panic`, `unreachable`,
  `indexing_slicing`, `arithmetic_side_effects`, `as_conversions`, casts numéricos,
  `disallowed_types`, `disallowed_methods`, `print_stdout`, `print_stderr`, `todo`, `unimplemented`,
  `dbg_macro`, `mem_forget`, `allow_attributes_without_reason`, `let_underscore_must_use`,
  `wildcard_imports`, `multiple_unsafe_ops_per_block`, `undocumented_unsafe_blocks`, `exit`,
  `disallowed_names`, `fn_params_excessive_bools`, `struct_excessive_bools`, `await_holding_lock`,
  `await_holding_refcell_ref`.
- `disallowed_macros` e `disallowed_fields` em `deny`; `excessive_nesting` em `warn`;
  `assert_is_empty` em `allow` com justificativa (o idioma `assert!(x.is_empty())` é melhor que a
  sugestão do clippy).

- Tamanho: `large_enum_variant` em `deny`; `result_large_err`, `large_types_passed_by_value`,
  `large_stack_frames`, `large_futures` em `warn`; `large_stack_arrays` em `deny`.
- Allow de workspace só quando `#[expect]` por arquivo não é viável, com justificativa no comentário
  e no design do crate: hoje `module_name_repetitions`, `similar_names`, `many_single_char_names`,
  `min_ident_chars`.

Adaptador ou crate de FFI que precisa de `unsafe` não herda o `forbid`: declara bloco de lints
próprio com `deny` e `#[allow(unsafe_code)]` pontual, `// SAFETY:`, ADR e miri ([03](03-testes.md) §9).

## 6. `allow` e `expect`

- Prefira `#[expect(lint, reason = "…")]`: ele falha quando a expectativa deixa de ser verdadeira
  (`unfulfilled_lint_expectations`).
- Todo `#[allow]` tem `reason`. `allow_attributes_without_reason` é `deny`.
- Allow de crate inteiro (`#![allow]`) exige ADR e escopo nomeado; nunca para calar um grupo.
- Não relaxe lint para compilar: corrija o código ou registre a exceção com população e validade.

## 7. Supply chain: `cargo-deny`

Template em [`templates/deny.toml`](../templates/deny.toml).

- `[advisories]`: `yanked = "deny"`; `ignore` vazio. Ignorar aviso exige ADR com motivo, versão e
  data de expiração.
- `[licenses]`: allowlist fechada (`MIT`, `Apache-2.0`, `Apache-2.0 WITH LLVM-exception`,
  `BSD-2-Clause`, `BSD-3-Clause`, `ISC`, `Unicode-3.0`, `Unicode-DFS-2016`, `Zlib`, `BSL-1.0`,
  `CC0-1.0`), `confidence-threshold = 0.8`.
- `[bans]`: `multiple-versions = "warn"`, `wildcards = "deny"`, `allow-wildcard-paths = true`
  (path interno não é wildcard de supply chain). Lista `deny` é por crate: entra o que aquele
  módulo não pode ter (por exemplo cliente HTTP inteiro no adaptador).
- `[sources]`: `unknown-registry = "deny"`, `unknown-git = "deny"`, allowlist só de crates.io.
- `.cargo/config.toml`: `min-publish-age = "7 days"` no registry de crates.io (janela de
  quarentena). O `Cargo.lock` continua autoritativo.

Dependência nova entra com justificativa no diff: o que ela resolve, por que o std ou um crate
existente não resolve, licença, manutenção e custo de compilação.

Texto e bytes também são verificados: `_typos.toml` (vocabulário pt-BR) no gate `doc.typos`, e
`.gitattributes` com LF global, binários intactos e convenções de linguist. Templates em
[`templates/typos.toml`](../templates/typos.toml) e
[`templates/gitattributes`](../templates/gitattributes).

## 8. Perfis

Template em [`templates/Cargo-workspace.toml`](../templates/Cargo-workspace.toml).

```toml
[profile.release]
overflow-checks = true
lto = "fat"
codegen-units = 1
panic = "abort"
strip = "symbols"

[profile.dev]
overflow-checks = true
debug-assertions = true

[profile.profiling]
inherits = "release"
strip = "none"
debug = 1
```

Overflow é erro, não wrap silencioso. `panic = "abort"` no release de biblioteca é decisão do crate
publicado, não de um adaptador isolado: registre no `MODULE.md` quando mudar.

Prova formal (Verus opcional, Sonar) e otimizações medidas têm contrato em
[12](12-verificacao-formal-e-qualidade.md) e [13](13-otimizacao-determinismo-e-garantia.md).

## 9. Comandos

O `verify` do crate orquestra; manualmente, o mínimo equivalente:

```bash
cargo fmt --all --check
cargo clippy --all-targets --all-features --locked -- -D warnings
cargo clippy --all-targets --no-default-features --locked -- -D warnings
cargo deny check
```

## 10. Não fazer

- Não fixe toolchain em `stable`.
- Não configure opção unstable de `rustfmt` no perfil padrão.
- Não duplique níveis de lint no `clippy.toml` nem limiares no `Cargo.toml`.
- Não rode `cargo fmt --all`/`cargo fix --all` sobre trabalho alheio.
- Não adicione `[lints] workspace = true` sem o bloco canônico na raiz — nem o contrário.
- Não ignore aviso de advisory sem ADR e data de expiração.
- Não troque dependência por conveniência nem adicione crate que repita capacidade existente.
