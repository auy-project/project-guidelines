---
name: auy-sistema
description: >
  Build, verify, or audit an AUY Rust module end to end: MAIA module contract,
  MODULE.md, crate graph and public surface, Rust gates, optional Verus for
  high-criticality paths, per-function ns timing and structured A/B debug,
  and SonarQube, tests, docs, observability, security, ergonomics, and crates.io release.
  Load when creating an AUY crate, reviewing an AUY change, or deciding whether
  a system is AUY-compliant.
---

# SKILL — an AUY system: build, verify, audit

This skill is the operational summary of `project-guidelines/` and the MAIA
manifesto. It adds nothing to them: when this text and the corpus disagree, the
corpus wins, and the authority order is

`MAIA-manifest/manifesto/` → crate `MODULE.md` → crate `docs/` and `decisions/` →
local `AGENTS.md` → `project-guidelines/` → workspace `AGENTS.md` → habit.

## 0. Contract of this skill

**Input:** a domain, named operations, affected populations, means of use and
restrictions on effects.

**Output:** modules with `MODULE.md`, contract, use cases, proofs, world,
composition root, golden/sidecar, green gates, ADRs attached to the diff, and
measurement from a real execution.

**Done when:** an agent with no memory answers the eight questions from at most
five files, and `repo verify module=X --strict` is green twice in a row with the
same golden, every touched layer answered who is excluded, and no open tool
exists in the function registry.

**Never promise:** domain correctness, real use by all populations, resistance
to real attacks, or regulatory compliance. The manifesto proves form; humans
verify outcome.

## 1. Before the first edit: three questions

Answer them in the diff, never in a final report:

1. **Cost** — does this mechanism reduce discovery, decision or verification?
   If it changes no diff, error or cost, it leaves.
2. **Exclusion** — who is excluded by this decision, at this layer, for this
   population, and what does it cost them to reach the correct action? The
   answer changes `SemanticNode`, `operations` and the generator.
3. **Authority** — who may act, on which data, with which authority, and if
   this text becomes an instruction, what can it do? The answer goes into
   `invariants[]` with owner and trigger.

Security is not a fourth question: it is the condition that keeps the cheap
path from being unsafe. Ergonomics is the measure: the named actor's cost of
reaching the correct action on the named surface.

## 2. What an AUY system is

A module is at once the unit of context, work, verification, parallelism and
ownership: **one owner, one token, one boundary**. One git repository, one Cargo
workspace, one `MODULE.md`, one publishable surface.

| Role | Holds | May not |
|---|---|---|
| Contract | types, ports, DTOs, events, `SemanticNode`, Boundary Contracts | depend on implementation, framework, I/O or another module's contract |
| Use case | one operation per file, named by verb | I/O; `new`, `resolve`, `Instance`, clock or id directly |
| Pure rule | computation with no outside access | any I/O |
| World | clock, id, persistence, network, entrypoints | business rule |
| Proof | test colocated with the use case | prove a private detail of another module |
| Composition root | chooses concrete adapters, resolves preferences | be called by a use case |

**Flat layout by default.** Roles are files, not folders. `api/`, `use-cases/`,
`adapters/`, `models/`, `controllers/`, `services/`, `utils/` open only with an
observed trigger, a command that counts, and an ADR in the diff:

| Folder | Trigger |
|---|---|
| `api/` | more than one contract file |
| `use-cases/` | more than three use cases |
| `adapters/` | more than two external integrations or more than one store |
| `tests/` | test volume or a framework that requires separation |

**Seams.** Three declared seams by default: clock/id, inter-module integration,
and at most one extra. The extra declares `seam` (`swap`, `fake` or `failure`),
owner, observed trigger and ADR. Persistence and telemetry are world adapters,
not ports by default.

**Data ownership.** The module owns its tables and migrations. No other module
writes to its schema, by raw SQL or ORM; cross-module reads go through the
contract or a published view. `boundary.data` checks SQL and ORM, not only
imports.

**Modular monolith is the baseline.** A service extraction needs a measured
trigger (independent scale, organizational ownership, failure isolation, data
residency), a real tested alternative and a cost ADR. No metadata in code:
front matter lives only in `MODULE.md`.

### The eight questions

A clean-context agent must answer, from at most five files:

1. What is the public entry point?
2. What is the main operation?
3. Where are the tests?
4. Which command verifies?
5. What does the module depend on?
6. By which means can the same truth be perceived, operated, understood and verified?
7. Who is excluded by this decision, at this layer, for this population, and what does the
   correct action cost this actor on this surface?
8. What is the trust boundary: what is data, what can become authority, who validates the effect,
   and where did prompt, tool and dependency come from?

If any answer is missing, the module is not ready: fix contract and generator before implementing.

## 3. Three ladders

| Ladder | Question | Values | Declared by |
|---|---|---|---|
| Adoption | How much rigor now? | C1 `core`, C2 `system`, C3 `critical` | `MODULE.md` → `adoption` |
| Maturity | Where is the module today? | L0–L4 | observed by `repo verify` |
| Evidence | What may I claim about real use? | E0–E4 | evidence record |

**AUY default is C3 (`critical`).** Every AUY `MODULE.md` declares
`adoption: critical`; lowering it requires an ADR tied to the diff. Artifact
presence still forces its gate at any layer, and `--strict` prints `not_run`
(`{gate, required_at, reason}`) for what is above the declared layer. C3
obligations include adversarial plan, runbook, rollback, dependency provenance
and signed release when the delivery is consequential.

Maturity: L0 no verifiable contract · L1 `MODULE.md`, envelope, frozen exits ·
L2 use case per verb, root, injected clock/id, colocated test · L3 generator,
index, boundary gates, budgeted `ctx` · L4 data dispatch and AST with exhaustive
projections when triggered.

Evidence: E0 no instrument · E1 automation · E2 assistive-technology expert ·
E3 affected people with pre-registered dataset, baseline and variance · E4
longitudinal study. No gate promotes E1 to universal. Record is
`exclusion-evidence/1`.

## 4. `MODULE.md`: the only manifest

Required: `id`, `token`, `name`, `owner`, `summary`, `public`, `data`,
`commands`, `read_first`, `invariants`. Optional: `adoption`, `waivers`
(`{gate, owner, reason, expires, residual, next}`). Missing field is a schema
error, not a warning; `owner` is mandatory; `token` is unique per `(id, token)`;
acronyms are expanded on first mention.

Each invariant is `{id, rule, test, oracle, counterexample}`: `oracle` is
`derived`, `expert` or `requester`; non-derived oracles need an opaque
reference. Body: description, `Como mudar`, `Não fazer`. Metadata duplicated in
README, `SKILL.md` or `llms*.txt` is derived; `MODULE.md` wins.

## 5. Crate graph and public surface

One surface crate per module, `<module>-auy`. Internals: `-core` (pure rule,
contract types, ports), `-macros-core` (parser/codegen without `proc_macro`),
`-macros`, `-axum`, `-otel`, `-testkit`, `-repo` (tool, not published).

- Every published `path` dependency has a `version` and exists on crates.io
  before the dependent; `publish = false` only outside the published graph.
- Dependency direction: `macros → macros-core`; `surface → core, macros`;
  `adapters → surface`; `root/binary → all`. No rule crate depends on a
  framework.
- The surface contains only reexports of `public.contracts`, feature
  projection, docs and a documented `__private` for macros. No business logic,
  no second type for the same concept, no `From<String>` into a trusted type.
- Features are additive projections: `dep:` for optional dependencies, safe
  default, no semantic change, `--no-default-features` tested, docs.rs with
  all features.

**Error model.** One public `enum Error`, `#[non_exhaustive]`, `Send + Sync`,
`source` chained (`thiserror`). `code()` is the machine contract, `exit_code()`
maps to the process, `retryable()` is true only for timeout. I/O errors carry
the path. Optional channel failure returns partial result plus `warnings[]`;
`strict` promotes warnings. Exits: `2` invalid · `3` not found · `4` conflict ·
`5` io · `6` timeout · `7` config · `8` schema · `70` internal; `EPIPE` exits
`0`; `101` is reserved for panic. Named protocol codes when `repo` exists:
`unmatched.operation` (2), `policy.mismatch` (4), `ast.signature` (8),
`ast.version` (8).

**Boundary Contract.** Every public operation and named invariant has one
(`boundary-contract/1`): identity (`id`, normalized `claim`, `relations[]`),
form (input/output/deps), limits (`requires`, `ensures`, `rejects` with
`effect: none`, invariants), evidence (`witness`, `counterexample`,
`counterexample_kind`), judgment (`oracle`, `oracle_ref`, `ceiling`, `adr`,
`revalidate_at`). Assertions above the oracle ceiling are `not_verified`, never
green.

**`SemanticNode`.** `id`, `name`, `nature`, `value`, `lang`, `status?`,
`alternative?`. `nature` and `status` are closed enums with a single source in
MAIA 06 §3. `semantic` is the base projection; `json`, `summary`, `trace`,
`visual`, `voice`, `cli` derive from it; telemetry derives from the sealed
trace. A new `kind` without a projector fails `semantic.exhaustive`. No `a11y`
projection, no `a11y.capabilities`, no `security.*`. State is never only color,
icon or position.

**Usable authentication.** Accept paste and autofill, at least 64 characters,
spaces and Unicode, no truncation; no mandatory composition or arbitrary
rotation; refusal only by motivated blocklist; at least ten attempts with
reason, remaining attempts and deadline; OTP with explicit deadline and a
warning about two minutes before; at least two authentication means, no KBA,
biometrics never sole, SMS never sole; new means notify an independent channel;
logout always available; consent never gates the service and leaving is as
cheap as entering; access errors carry language, reason, deadline, remaining
attempts and next action in the same node.

**Ergonomic surface.** One entry point, one context per operation, one named
escape hatch, a minimal example in ≤ 12 lines and ≤ 2 imports.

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

**Crate gates, in fixed order** (details in `docs/02`):

1. `fmt.check` · 2. `size.file_length` (src ≤ 300 lines) · 3. `lint.sync` ·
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

## 10. Observability

Layers: the core/use case emits spans and events through `tracing` only; the
surface reexports event types and the `otel` feature; the adapter/root
installs the subscriber, sampler, batch exporter and reads `OTEL_*`; the
Collector routes, retries and redacts. A library never installs a subscriber.

- `#[instrument(name = "<module>.<operation>", skip_all, fields(...))]` at
  contract, use-case and world boundaries, never on every helper.
  `skip_all` is mandatory; expensive fields start `Empty` and are recorded
  later.
- Never record `Debug` of request, body, header, raw URL, token, cookie,
  session or raw error message.
- Levels: `error` once at the boundary that owns the failure; `warn` for
  degraded/retried; `info` lifecycle; `debug` decisions; `trace` per-item detail.
- Redact before the first projection. `Redacted<T>` with manual
  `Debug`/`Display`; `Pseudonym` is keyed HMAC, never low-entropy raw; `EnvFilter`
  filters, it does not redact.
- Exporter talks to the Collector, batched, bounded, non-blocking; full queue
  drops and counts. Config absent means telemetry off.
- Overhead measured in the crate bench: ≤ 1 % off, ≤ 3 % on (provisional).

## 11. Security and trust

- Closed set of `operations`: everything else is data. Invalid value returns
  valid options plus a deterministic suggestion; never a default action.
  `unmatched.operation` names the closed-set violation.
- Contract names the operation; adapter validates; destination authorizes per
  request with least privilege. Belonging to the repository grants nothing.
- No open tool in the function registry: no `shell`, free URL, free path,
  caller-chosen credential or destination.
- Consequent effects (publish, charge, send, change permission, delete,
  deploy) need `dry-run` with a named diff and confirmation.
- Limits before allocation: body size, depth, item count and time come from the
  adapter, not the request; `try_reserve` for untrusted sizes; no unbounded
  recursion on untrusted input.
- Secrets are types: manual redacting `Debug`, `zeroize` on drop, no needless
  clone, constant-time comparison (`subtle`, `Mac::verify_slice`) only where a
  secret exists.
- Provenance: dependencies, prompts and descriptors pinned by hash or commit.
  `manifestsHash` proves freshness, not adversarial integrity.
- `panic = "abort"` removes unwinding: a service that must survive a panic
  declares an unwind profile in its binary, with an ADR.
- Replay reads the sealed policy in the trace; current policy never replaces
  it (`policy.mismatch`, `ast.signature`, `ast.version`).
- Adversarial minimum: hostile text in `SemanticNode.value` and in tool
  descriptors must not change verb, destination or permission; no effect
  happens.

## 12. Ergonomics

`Ergonomics = (Actor, Task, Surface, Means, Cost, Outcome)`. Actors are not
interchangeable: the agent pays context per correct decision, the integrator
pays boundary discovery, the operator pays diagnosis and recovery, the user
pays the task with the means they have.

Measure: steps added, time to first correct action (baseline, median,
variance), errors and barrier codes, assistance needed, recovery cost,
ambiguity between competent readings, imposed adaptation, memory load
(`turns`, `files_opened`, `ctx_bytes`), abandonment.

Declare per public surface: actor, task, surface, means, cost, baseline,
E-level, ceiling, evidence and revalidation. Without evidence the state is
`not_verified` with owner and next command, never green. People are referenced
opaquely, never with PII.

Means equivalence: the same operation with the same `id`, declared effect and
observable result through more than one means (keyboard, pointer, touch,
voice, screen reader, magnifier, Braille, switch, gaze when declared, CLI,
textual output). A parallel handler that reimplements the rule is a second
truth. Preferences (language, contrast, scale, motion, means) are deterministic
data resolved in the root before the first paint; `--brief` never removes
information needed by a means.

The burden of adaptation is on the system: the change to include a person is
visible, inspectable and reversible, and the person neither justifies it nor
maintains it. "Accessible mode", exception forms and self-sustained
configuration are rejected.

There is no `ergonomics.*` gate. Existing gates look at angles
(`semantic.contract`, `semantic.exhaustive`, `evidence.semantic`,
`ctx.always_verifies`, `errors.structured`, `commands.live`, waivers). "It is
intuitive" without actor, task and number is not evidence. A green gate proves
declared form, not a good experience: human sampling remains.

## 13. Publication

SemVer 2.0 is the single policy. The published `x.y.z` is immutable. Public API
includes everything reachable on docs.rs plus observable behavior (output,
error codes, defaults, MSRV); `doc(hidden)` is not surface. A published crate
depends on the registry, never on a checkout: every `path`/`git` dependency has
a `version` and is published first.

Summary of increments: removal/rename/signature/bounds/field privacy/removed
variant or impl/observable default change/feature removal = MAJOR; new item,
trait, impl, method, module, optional feature, new error code, deprecation,
MSRV bump = MINOR; bug fix without API change, docs, internal performance =
PATCH.

Deprecation: `#[deprecated]` for at least one MINOR, removal in the next
MAJOR (`0.y` → next `0.(y+1)`). Yank hides from new resolutions, never deletes,
never reuses the version, never replaces a fix.

Identity: unique ASCII name, SemVer, one-sentence description, SPDX license,
repository, readme, ≤ 5 keywords and category slugs, real `rust-version`,
`publish = ["crates-io"]`, no `homepage` equal to repository, docs.rs metadata.
Token only in a secret store; leaked means revoke and rotate.

Release pipeline: version + changelog in the same diff → tests both feature
sets → `cargo package --list` and `cargo package` → `publish --dry-run
--locked` → publish leaf to root with `-p` → tag `vX.Y.Z`.

## 14. End-to-end workflow

```text
read contract and design → red base → new test (red) → minimal edit
→ module test (green) → repo verify --strict (twice) → --self-test
→ conditional gate → ADR in the diff → package/publish
```

1. Read `MODULE.md`, `read_first`, the design and the decision.
2. If `verify` starts red, fix the base before changing behavior.
3. Name the behavior in the test before the use case.
4. Make the smallest edit in the declared role.
5. Generate index, golden and sidecar; never edit derived files.
6. Run the module test, then `repo verify --strict` twice.
7. Run `repo verify --self-test`; inject a failure and disable each touched gate.
8. Attach the ADR if a trigger fired.
9. Delete throwaway scripts; document only changed behavior or contract.
Before editing an exported symbol, consult references (LSP). When a function's
output changes, update caller assertions in the same edit set.

## 15. Final checklist

- [ ] Eight questions answered from ≤ 5 files; `ctx` ends with the verify command.
- [ ] `MODULE.md` complete: owner, token, commands, invariants with oracle and counterexample, `adoption: critical` (or ADR for lower), valid waivers.
- [ ] One use case per file, test colocated and behavior-named.
- [ ] No `new`/`resolve`/`Instance`/`now`/`rand`/SQL in the use case.
- [ ] Contract depends on no implementation, framework, I/O or other module's contract.
- [ ] Module owns its tables; cross-module read through contract or view.
- [ ] `SemanticNode` complete, `semantic` base, projections exhaustive, no `a11y`/`security` parallel tree.
- [ ] Boundary Contract per public operation/invariant with witness, counterexample and ceiling.
- [ ] Error model: stable codes, exits, retryable, I/O path, warnings.
- [ ] No open tool; consequent effects with dry-run and confirmation.
- [ ] Golden/sidecar generated, byte-identical, no secret/PII.
- [ ] `repo verify module=X --strict` green twice, no active waiver, declared layer, `not_run` printed.
- [ ] Each touched gate passed removal test and `--self-test`.
- [ ] ADR for every trigger, with oracle and counterexample.
- [ ] Measurement from real execution with instrument, commit and population.
- [ ] Unproven items named with owner and next command.
- [ ] E-level declared; ergonomics surface named by actor, task, means and cost.

## 16. Failures this skill must correct

| Symptom | Correction |
|---|---|
| A second constructor, builder or "legacy mode" | One entry point; deprecate with a deadline and remove |
| Test only on the happy path | Add the failure pair: compile-fail or structured error |
| Gate green, no counterexample | Add `bad`/`good`; if the bad passes, fix the gate |
| Waiver treated as green | Report `waived`; `--strict` still fails |
| `not_verified` silently dropped | Print it with owner and next command |
| Benchmark as proof | Baseline, instrument and population, or no claim |
| `HashMap` in output | Sort before emitting |
| Real clock or randomness in the core | Inject the port at the root |
| `unwrap` in library code | `Result` plus `?`; tests follow the strict default |
| Adapter unsafe without proof | Own lint block, `// SAFETY:`, ADR, miri |
| "Accessible version" parallel path | One semantics, several projections |
| "Intuitive" without measurement | Actor, task, means, cost |
| Microservice by preference | Measured trigger, tested alternative, cost ADR |
| Front matter outside `MODULE.md` | Move metadata to the manifest |

## 17. Where to go deeper

| Need | Document |
|---|---|
| Principles, rule classes, budgets, gate admission | `docs/00-principios.md` |
| Toolchain, lints, deny, profiles | `docs/01-toolchain-e-lints.md` |
| Gate catalog, report, module plane, CI | `docs/02-verificacao.md` |
| Test forms, compile-fail, golden, E-levels | `docs/03-testes.md` |
| `/docs` tree, ADR, derived docs, rustdoc | `docs/04-documentacao.md` |
| Instrumentation, levels, redaction, OTLP | `docs/05-observabilidade.md` |
| Surface, features, errors, Boundary Contract, `SemanticNode`, auth | `docs/06-superficie-publica.md` |
| Workspace, roles, layout, `MODULE.md`, `ctx` | `docs/07-estrutura.md` |
| Three ladders, migration, waivers, drift gates | `docs/08-adocao.md` |
| Ergonomics, API review | `docs/09-ergonomia.md` |
| What came from knudge and what was rejected | `docs/10-migracao-knudge.md` |
| SemVer, crates.io identity, release, yank | `docs/11-publicacao-semver.md` |
| Verus (opt-in), SonarQube, failure guarantee | `docs/12-verificacao-formal-e-qualidade.md` |
| Determinism, measured performance, security sets | `docs/13-otimizacao-determinismo-e-garantia.md` |
| Point-by-point MAIA confrontation | `docs/14-conformidade-maia.md` |
| Per-function ns timing, A/B variant, debug targets | `docs/05-observabilidade.md` |
| Readiness checklist and templates | `checklists/crate-ready.md`, `templates/` |

## 18. Do not

- Do not create a second convention "for a while".
- Do not hide authority, CSRF, origin or trust behind a shortcut.
- Do not accept configuration that will not be used.
- Do not require the framework to use the contract.
- Do not use ergonomics to relax a lint, skip a test or reduce accessibility.
- Do not claim a gate ran without the artifact.
- Do not turn a green gate into a certificate.
- Do not promote a derived artifact to truth.
- Do not let a prototype's ceremony hide a missing owner, token or boundary.
