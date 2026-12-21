# Parte 3 — Observabilidade, segurança, ergonomia e publicação

[Anterior: verificação, Rust, testes e documentação](02-verificacao-e-rust.md) · [Índice](../SKILL.md) · [Próxima: workflow e checklist](04-workflow-e-checklist.md)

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

Reference implementation: [docs/15-caso-router-auy.md](../docs/15-caso-router-auy.md) maps the `router-auy` 0.2.0 surface,
decisions, readability and ergonomics into reusable patterns R1–R11. Copy the form, not the
framework types.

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
