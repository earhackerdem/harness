# Plan — C-07-lab-fixes

Status: APPROVED
Date: 2026-10-09 · Approved by: Saúl Pérez (author) on 2026-10-09 ("procede")

## Goal
The lab's five frictions and the barrier hole are fixed in the template, and Execution granularity is enforced by `tdd-check`.

## Scope / Out of scope
- In: `guard-git-add.py` (shlex, heredoc, `-C`/`cd`), `guard-commands.py` (role write rule), `tester.md`/`implementer.md` rule, `tdd-check.py` (groups), `gate-plan.py` + `_config.py` (`plan_file`), `skills-check.py` (foreign), `Makefile` (`-include project.mk`), `new-project.sh` (excludes), docs (updating, epe-cycle, ides), D16, inbox rows closed, three new rows (fixed cost, nohup, pending lab), sync.
- Out: OpenSpec engine (`changes.engine`), tasks template injection into OpenSpec (comes with the engine), the second-increment lab.

## Interface contract
`harness.json → plan_file: "plan.md"`; `tdd-check`: exit 1 with `groups N · test commits M` when M < N; `guard-commands` reason text "must be written with Edit/Write"; `skills-check` line `ℹ foreign skills in .claude/skills (not managed by the harness): …`.

## Tickets
| ID | Type | Description | AC | Execution |
|---|---|---|---|---|
| T-01 | development | guard-git-add rewrite + payloads | AC1 | single (payload tests; no runner in this repo) |
| T-02 | development | guard-commands role rule + agents rule + payloads | AC2 | single |
| T-03 | development | tdd-check groups + fake repo cases | AC3 | single |
| T-04 | development | gate-plan plan_file + payloads | AC4 | single |
| T-05 | configuration | skills-check foreign, Makefile include, generator excludes | AC5 | single |
| T-06 | docs | docs, D16, inbox, sync, checks ×3 | AC6 | single |

## Test plan
| AC | Test |
|---|---|
| AC1 | payloads: commit -m with `-authors` pass · heredoc mention pass · `-C other` broad add pass · broad add, dot add, commit all, `-am` block |
| AC2 | payloads: implementer `cat > src/x.py` block · tester `tee tests/t.py` block · implementer `echo hi` pass · no role `cat > src/x.py` pass |
| AC3 | fake repo: tasks with 2 groups, 1 red → exit 1; 2 reds → exit 0; no tags → unchanged |
| AC4 | payload with `plan_file: design.md` approved → pass; default unchanged |
| AC5 | foreign folder in scratch `.claude/skills` → info, 0 errors; shadowing folder → error; `project.mk` target runs; generated project has no VERSION/CHANGELOG |
| AC6 | doctor + skills-check ×3 |

## Gate that closes the work
All the above green.
