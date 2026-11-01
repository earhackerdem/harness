# Plan — C-18-agent-run-validation

Status: APPROVED
Approved: 2026-11-01, by delegation of Saúl Pérez (author), via `/epe-autopilot`: «Corre el ciclo con /epe-autopilot de punta a
punta y sin pausas».

## Goal
`make validation-check` refuses to hand `validation.md` to the human while a criterion has no attempt to break it (six
categories, each a case or a reason) or a case has no agent result with its artifact; the skills run `## Setup` and every case
first.

## Scope / Out of scope
- In: development `validation.md` template; `scripts/validation-check.py` + `make validation-check`; `epe-3-execute`,
  `epe-5-apply`, `epe-autopilot`, `epe-4-review`; `docs/validation.md`; `memory/research/edge-cases.md`; AGENTS.md (Execute row,
  repo map), `docs/epe-cycle.md`; version 0.4.7.
- Out: content flavor template; running Playwright from the harness; a `harness.json` key for property/mutation testing; the
  human's box.

## Design
`validation-check.py [--stage cases|ready] [change_dir]` (default: `.epe/active`). Grammar it reads:
- `## Setup`: a fenced block with ≥ 1 command, or `Commands: none — <reason>`; `Ready when: <url or output>`; `Run: <command>`.
- `### AC<n> — …` sections; inside, a table whose header has `Case | Technique | Attempt | Expected | Agent result | Evidence`
  (order free), rows `AC<n>.<m>`; `Not applicable: <category> — <reason>[; …]` lines, `all` excuses the six.
- Categories: `boundary`, `invalid`, `zero-many`, `interruption` (alias `concurrency`), `permission`, `dependency`; `happy` is
  required once. Other techniques are free.
- `cases`: setup present; every story AC (`story.md`, `**AC<n>` or `#… AC<n>`) has its section; ids valid and unique; attempt and
  expected filled (no `<placeholder>`); one happy; six categories accounted.
- `ready`: `cases` + result `PASS` | `FIXED <ref>` | `ESCALATED <ref>`; `PASS`/`FIXED` with evidence, and every path-like token
  of it existing (change folder, then cwd); `Expected` equal to the first committed one unless `(revised: <reason>)` (git
  `--follow`); warning for cases first committed with a result.
- Exit 0 ready, 1 problems, 2 no change folder / no `validation.md`. Messages name the case or criterion and the fix.

## Interface contract
CLI above; `make validation-check [CHANGE=<folder>] [STAGE=cases]`. Output last line: `validation.md: ready …` or
`validation.md: NOT ready — <n> problem(s)`.

## Files to touch and citer inventory
| File | What changes | Who cites it |
|---|---|---|
| `.agents/skills/epe-0-new/templates/development/validation.md` | new structure | epe-0-new SKILL tree, epe-3-execute deliverables |
| `scripts/validation-check.py` (new), `Makefile` | gate + recipe | AGENTS.md repo map, docs/validation.md |
| `.agents/skills/epe-3-execute/SKILL.md` | cases before the first task; step 2 runs them; deliverable line | epe-5-apply:21, epe-6-archive:10/20 («exploratory pass»: still true) |
| `.agents/skills/epe-5-apply/SKILL.md`, `epe-autopilot/SKILL.md`, `epe-4-review/SKILL.md` | the gate at each hand-over | — |
| `AGENTS.md`, `docs/epe-cycle.md`, `docs/validation.md` (new) | one line each / the method | — |
| `memory/research/edge-cases.md` (new) | verified facts | docs/validation.md |
| `VERSION`, `harness.json` | 0.4.7 | — |

## Affected decisions
None contradicted. D9 (English) followed; D18 (read once) untouched: the cases are written once from `story.md`.

## Tickets
| ID | Type | Description | AC | Execution |
|---|---|---|---|---|
| T1 | tests | `changes/C-18-agent-run-validation/check.sh` (fixtures inline), red on 0.4.5 | all | single |
| T2 | development | gate + recipe | AC2-4, AC6 | single |
| T3 | docs | template, skills, docs, research, version | AC1, AC5, AC6 | single |

`single`: `harness.json → code` is empty; the red is still committed first as `test:`.

## Test plan
| AC | Check (`check.sh`) |
|---|---|
| AC1 | template has `## Setup`, `Ready when:`, `Run:`, the six-column header, a human `[ ]` box and an agent column |
| AC2 | fixtures: pending / FAIL / PASS with missing png → exit 1 naming each; all resolved → exit 0 «ready» |
| AC3 | fixtures: missing AC3, AC2 happy only, AC1 four categories unaccounted, N/A without reason → exit 1; covered/excused → 0; same with `STAGE=cases` |
| AC4 | temp git repo: commit pending cases, change an `Expected` → exit 1 naming it; `(revised: …)` → 0; untracked → skipped and said |
| AC5 | each skill names `make validation-check`, setup first, `FIXED`, screenshots; epe-3-execute `STAGE=cases` |
| AC6 | stdlib-only imports; `ast.parse(feature_version=(3,8))`; check.sh runs on `/bin/bash` 3.2; docs and research name categories, sources, Playwright platforms, property/mutation |

C-18's own `validation.md` (dogfood) passes `make validation-check CHANGE=changes/C-18-agent-run-validation`.

## Risks
A format nobody fills gets bypassed: the template carries a filled example row per category. A gate too strict for real projects:
the first real run (odoo-harness PR #37) will measure it; adjustments go through a meta-improvement.

## Gate that closes the work
`bash changes/C-18-agent-run-validation/check.sh .` → 0 WRONG; C-11…C-16 checks pass; `scripts/doctor.sh`, `skills-check`.
