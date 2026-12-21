# Parte 4 — Workflow, checklist, falhas e leitura adicional

[Anterior: observabilidade, segurança, ergonomia e publicação](03-observabilidade-e-publicacao.md) · [Índice](../SKILL.md)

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
| Principles, rule classes, budgets, gate admission | [docs/00-principios.md](../docs/00-principios.md) |
| Toolchain, lints, deny, profiles | [docs/01-toolchain-e-lints.md](../docs/01-toolchain-e-lints.md) |
| Gate catalog, report, module plane, CI | [docs/02-verificacao.md](../docs/02-verificacao.md) |
| Test forms, compile-fail, golden, E-levels | [docs/03-testes.md](../docs/03-testes.md) |
| `/docs` tree, ADR, derived docs, rustdoc | [docs/04-documentacao.md](../docs/04-documentacao.md) |
| Instrumentation, levels, redaction, OTLP | [docs/05-observabilidade.md](../docs/05-observabilidade.md) |
| Surface, features, errors, Boundary Contract, `SemanticNode`, auth | [docs/06-superficie-publica.md](../docs/06-superficie-publica.md) |
| Workspace, roles, layout, `MODULE.md`, `ctx` | [docs/07-estrutura.md](../docs/07-estrutura.md) |
| Three ladders, migration, waivers, drift gates | [docs/08-adocao.md](../docs/08-adocao.md) |
| Ergonomics, API review, `router-auy` reference case | [docs/09-ergonomia.md](../docs/09-ergonomia.md), [docs/15-caso-router-auy.md](../docs/15-caso-router-auy.md) |
| What came from knudge and what was rejected | [docs/10-migracao-knudge.md](../docs/10-migracao-knudge.md) |
| SemVer, crates.io identity, release, yank | [docs/11-publicacao-semver.md](../docs/11-publicacao-semver.md) |
| Verus (opt-in), SonarQube, failure guarantee | [docs/12-verificacao-formal-e-qualidade.md](../docs/12-verificacao-formal-e-qualidade.md) |
| Determinism, measured performance, security sets | [docs/13-otimizacao-determinismo-e-garantia.md](../docs/13-otimizacao-determinismo-e-garantia.md) |
| Point-by-point MAIA confrontation | [docs/14-conformidade-maia.md](../docs/14-conformidade-maia.md) |
| Per-function ns timing, A/B variant, debug targets | [docs/05-observabilidade.md](../docs/05-observabilidade.md) |
| Readiness checklist and templates | [checklists/crate-ready.md](../checklists/crate-ready.md), [templates/](../templates/) |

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
