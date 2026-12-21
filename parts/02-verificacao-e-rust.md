# Parte 2 — Verificação, Rust, testes e documentação

[Anterior: contrato, sistema e superfície](01-contrato-e-superficie.md) · [Índice](../SKILL.md) · [Próxima: observabilidade, segurança, ergonomia e publicação](03-observabilidade-e-publicacao.md)

## 6. Verification: two planes

| Plane | Signal | Source |
|---|---|---|
| Module (MAIA) | `repo verify module=X --strict` | MAIA 04/19/20, `specs/` |
| Crate (Rust) | `tools/verify.sh`, `run.sh verify`, crate `repo` | `project-guidelines` 02 |

They meet at `MODULE.md` → `commands.verify`. `repo` is the canonical module
path and exposes `gen`, `index`, `ctx`, `test`, `verify`, `run`, `replay`; a
`run.sh` or `tools/verify.sh` is a thin alias, never a second interface.

**A gate is not a boolean.** `Gate = (id, claim, artifact, signal, verdict,
not_proven, owner, version)`; `Verdict = Pass | Fail | NotVerified | Waived`;
`not_run` is not a verdict. A gate is not a test, checklist or seal. Report
record: `{id, status, claim, not_proven, file, line, hint, ms}`; `not_verified`
exists only in evidence gates; `waived` is never `pass` under `--strict`;
composite claim never exceeds the weakest gate. Release with pending items is
a human ADR, not a gate.

**Crate gates, in fixed order** (details in [docs/02](../docs/02-verificacao.md)):

1. `fmt.check` · 2. `size.file_length` (≤ 500 lines per editable file; [16](../docs/16-limite-de-500-linhas.md)) · 3. `lint.sync` ·
4. `lint.clippy` (all features) · 5. `lint.clippy.min` (no default) ·
6. `doc.build` · 7. `doc.links` · 8. `doc.typos` · 9. `test.unit` ·
10. `test.integration` · 11. `test.compile_fail` · 12. `test.e2e` ·
13. `test.property` · 14. `test.no_default` · 15. `deps.policy` ·
16. `deps.unused` · 17. `feature.matrix` · 18. `api.snapshot` · 19. `api.semver` ·
20. `manifest.identity` · 21. `pkg.check` · 22. `pkg.dry_run` ·
26. `quality.sonar.token` · 27. `quality.sonar` ·
28–32. `obs.instrument.*` (per-function, global).

Conditional: `proof.verus`, `proof.no_cheating`, `proof.fmt`, `msrv.check`,
`miri.smoke`, `loom.concurrency`, `mutants.contract`, `fuzz.continuous` (outside `verify`).

**Module base gates:** `manifest.valid`, `token.unique`, `surface.exports`,
`boundary.imports`, `boundary.data`, `test.located`, `commands.live`,
`verify.only_gate`, `ctx.always_verifies`, `index.fresh`, `gen.only_path`,
`determinism.injected`, `errors.structured`, `dispatch.fail_loud`;
`secrets.absent` with CLI and golden; `semantic.contract`,
`semantic.exhaustive`, `evidence.semantic` on product surface.

**Admission of a new gate:** observable signal, actionable error, named
population, removal test, baseline measurement, versioned counterexample,
declared ceiling (`claim`/`not_proven`), owner and version; plus an ADR tied to
the diff. `bad`/`good` fixtures are mandatory; mutation must change the
verdict. Do not weaken a gate in the diff that needs it.

**Waivers** never disable: `{gate, owner, reason, expires, residual, next}` in
`MODULE.md`; expired, ownerless or out-of-catalog waivers fail
`manifest.valid`; `manifest.valid` and `verify.only_gate` are not waivable.
**Self-test:** `repo verify --self-test` runs every `bad`/`good` pair and
mutation; the author of the diff never runs their own adversarial canary.
**Independence:** the verifier reads the sealed artifact by its own path, never
reusing the generator. **Lifecycle:** `active → deprecated → removed` with
`deprecated_at`, `replaced_by`, `removed_at`.

**Verus (opt-in).** Verus is not a default gate. Adopt it only for a high-criticality pure core
declared as opt-in in `MODULE.md` with the covered functions and the `trusted`
boundary. Evidence must justify the cost: a stateful algorithm, an invariant the type system cannot
carry, or unsafe-adjacent code. Plain enums, validators and byte compares are covered by types and
compile-fail fixtures. Once adopted: model `View`/spec before the implementation, keep the public
API free of `requires` (type invariants carry well-formedness), confine `assume`, `admit`,
`external_body` and `assume_specification` to a documented `#[verus::trusted]` module, run
`--no-cheating`, `verusfmt --check` and a pinned release (never latest). Annotated code still
builds normally (ghost erasure); a missing tool reports `not_measured`, never green.

**SonarQube.** `sonar-project.properties` at the root, token only in the runner secret, URL in a
variable, full checkout, quality gate blocking with timeout 300 s; imported coverage is
observation, never a percentage gate. It measures trend, not proof.

**CI** runs the same commands as local `verify` on the pinned toolchain, except
the declared CI-only jobs (full Verus proof when opted in, SonarQube). Separate jobs by
nature, pinned actions, `--locked`, cache never changes the result.

**Budgets:** ≤ 5 files for the eight questions; `ctx --brief` ≤ 12.288 bytes;
`ctx` < 1 s; module test in seconds; `verify --strict` < 60 s; two identical
runs; unit 10 ms, integration 1 s, e2e 5 s.

**Derived artifacts:** index, golden, sidecars, fakes, fixtures and handoff are generated,
byte-stable for the same inputs, and never edited by hand.

**`ctx`:** fixed order (`MODULE.md`, contract, use case, test, pure rule, recipe, command); a cut
declares `included`, `dropped` and `reason`, and never removes information a means needs
(keyboard, screen reader, contrast, text scale). It always ends with the verify command.

## 7. Rust rules

- Edition 2024, resolver 3. Development toolchain 1.100; MSRV per crate
  (`router-auy`/`css-auy` 1.92); `html-auy` pins the exact patch for trybuild
  snapshots. Never raise MSRV or toolchain without a recorded decision.
- `#![forbid(unsafe_code)]` in library and surface. An adapter/FFI crate that
  needs `unsafe` declares its own lint block (`deny` plus a scoped allow with a
  `// SAFETY:` comment), an ADR, and miri.
- Lints are contract: no `unwrap`, `expect`, `panic`, `unreachable`, indexing,
  arithmetic side effects, `as` casts, printing, `todo`, `dbg`, wildcard imports
  or reasonless allows. Every allow has a reason; fix the code, do not relax the
  lint.
- `rustfmt.toml` uses stable options only (`max_width = 100`).
- Profiles: `overflow-checks = true` in every profile, fat LTO,
  `codegen-units = 1`, `panic = "abort"` in release, symbols stripped.
  Overflow is an error, not a silent wrap.
- Determinism by injection: clock, id, randomness, locale and environment enter
  through ports in the composition root. `HashMap` never crosses an output
  boundary; sort before emitting. No `algebraic_*` float methods or implicit
  FMA when the value is observable.
- Performance is measured, never asserted: baseline, instrument, population.
  Reuse buffers, reserve trusted capacity (`try_reserve` for untrusted input),
  prefer `Cow`, `Arc<str>`, `Box<[T]>`, avoid intermediate `collect`, use
  `#[cold]` for error paths, no `target-cpu=native` in published releases, no
  custom allocator without a measured profile.
- Error handling: `Result` plus `?`; `thiserror` in libraries; no `Box<dyn
  Error>` at the boundary; no `unwrap` anywhere by default (tests follow the strict default,
  migration exception by ADR).

## 8. Tests

Weight by discovery cost: **compile proof** (types, `tests/ui`, Verus when opted in) first;
**e2e of policy and failure tests** second; **unit and integration** as the
mandatory minimum where proof cannot reach (I/O, adapter, serialization,
external state, and the `trusted` boundary when Verus is adopted). A runtime test that repeats
a proven fact is redundant; a path outside proof with no test is a hole. No required layer is
optional; Verus enters only where declared. Per-function `auy_trace!`/`auy_trace_result!` from
`telemetry-auy` is mandatory on the operation function.
- Forms: `tests/ui/*.rs` with `// invariant:` and `// expected:` headers,
  `.stderr` reviewed as golden, `tests/ui-pass/` for what must compile; unit in
  `src/<subject>.test.rs`; integration in `tests/<contract>.rs`; e2e with the
  real adapter (local port, `tempdir`, no external service); property with
  `proptest` and committed regressions; fuzz in the excluded nightly
  workspace; miri smoke only where `unsafe` exists; loom only for own
  concurrency primitives.
- Test names describe behavior, one act, no logic except named
  stress/crash-injection harnesses. No `sleep`, real clock, network or shared
  state. Seeds committed.
- Strict test code by default (no `unwrap`/`expect`/`panic`/print/indexing);
  a migration exception is an ADR with validity. Use `?` in tests returning
  `Result`, `assert!(matches!(...))`, let-else, `.ok() == Some(value)`.
  `let _ = expr;` is always forbidden.
- Golden: small, normalized (`<ROOT>`, `<NAME>`), versioned; sidecar with
  exactly eight keys in order (`format`, `generator`, `module`, `verb`,
  `contract_schema`, `input_fingerprint`, `marker`, `golden_sha256`); never in
  `ctx`; regenerated as a reviewed diff.
- Do not test framework wiring, getters, `assert!(true)`, source text,
  generated code of a tested tool, incidental defaults, or behavior written
  only to have a test.
- Flaky test is a bug: fix or delete; no quarantine. `#[ignore]` needs owner,
  reason and expiry.
- Product evidence: E-level declared; gate green is E1; E2+ needs an
  assistive-technology expert; E3 people; E4 longitudinal.

## 9. Documentation

`/docs` is the single documentation home; only `MODULE.md`, the crate README
and rustdoc live outside. Canonical tree: `docs/README.md` map, `design/`
(numbered), `adr/` (four digits), `ref/` (stable names), `usage/`, `ops/`,
`evidence/`.

Authority: `MODULE.md` > rustdoc (surface contract) > `adr/` (latest decision
wins over design) > `design/` > `ref/` (derived) > `usage/`/`ops/` > README
(summary) > `SKILL.md`/`llms*` (auxiliary, never normative).

- Derived artifacts carry `@generated by <command> — do not edit`; edit the
  source and regenerate.
- ADR is one page, attached to the diff, with `Gatilho`, `Pedido`, `População
  afetada`, `Oráculo`, `Contraexemplo`, `Alternativa real`, `Escolha`,
  `Consequência`, `Não provado`, `Gatilho de reavaliação`. Accepted ADR is never
  edited; a new one supersedes it.
- Rustdoc: crate-level `//!` with what the contract guarantees and does not;
  `///` on every public item; `# Errors`, `# Panics`, `# Safety` where
  applicable; examples compile; intra-doc links; docs.rs all features.
- No front matter except `MODULE.md`; no secrets, PII, absolute paths,
  generated timestamps or random ids in docs, golden or context.
- Budget: README ≤ 60 lines; ADR one page; one theme per design doc.
