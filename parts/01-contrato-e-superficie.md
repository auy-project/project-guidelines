# Parte 1 — Contrato, sistema e superfície

[Índice do SKILL](../SKILL.md) · [Próxima: verificação, Rust, testes e documentação](02-verificacao-e-rust.md)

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

Exception in `router-auy`: parser/codegen lives inside `<module>-macros/src/codegen`; no `-macros-core` crate exists and the consumer declares only the surface crate.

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
