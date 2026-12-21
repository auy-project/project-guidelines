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

## Parts

The skill is complete in four parts, in reading order. Read the part that matches
the task; sections keep their original numbers and text.

| Part | Sections | Content |
|---|---|---|
| [01 — Contract, system and surface](parts/01-contrato-e-superficie.md) | 0–5 | Contract of this skill, three questions, what an AUY system is, three ladders, `MODULE.md`, crate graph and public surface |
| [02 — Verification, Rust, tests, documentation](parts/02-verificacao-e-rust.md) | 6–9 | Two verification planes, crate and module gates, Rust rules, tests, documentation |
| [03 — Observability, security, ergonomics, publication](parts/03-observabilidade-e-publicacao.md) | 10–13 | Observability, security and trust, ergonomics, publication |
| [04 — Workflow, checklist, failures, deeper reading](parts/04-workflow-e-checklist.md) | 14–18 | End-to-end workflow, final checklist, failures to correct, where to go deeper, do not |

The file-length norm (`size.file_length`, 500 lines per editable file) has one
source: [docs/16-limite-de-500-linhas.md](docs/16-limite-de-500-linhas.md).
The canonical gate order is in [docs/02-verificacao.md](docs/02-verificacao.md).
