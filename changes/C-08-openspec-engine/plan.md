# Plan — C-08-openspec-engine

Status: APPROVED
Date: 2026-10-10 · Approved by: Saúl Pérez (author) on 2026-10-10 ("haz las primeras 2")

## Goal
`engine: openspec` works end to end on a generated project with the harness rules travelling through OpenSpec's own schema and config.

## Scope / Out of scope
- In: `scripts/openspec-engine.sh`, templates `templates/openspec/{design,tasks,config-rules}`, `epe-new.sh`, `new-project.sh` (`ENGINE`), Makefile (`engine-openspec`, `new ENGINE=`), `_config` keys, `board.py`, `doctor.sh`, five skills' engine sections, `docs/engines.md`, README, AGENTS, D17.
- Out: adopt with ENGINE (run `make engine-openspec` after adopt), exploration as an OpenSpec artifact in the DAG (kept as a harness file), measuring the engine arm with the runner (next).

## Interface contract
`harness.json`: `engine: "epe"|"openspec"`, `openspec_version`, `plan_file`. `make engine-openspec [TOOLS=…]`. `.epe/active = openspec/changes/<id>`. Schema `harness-epe` in `openspec/schemas/`.

## Tickets
| ID | Type | Description | AC | Execution |
|---|---|---|---|---|
| T-01 | development | engine script + templates + wiring | AC1, AC3 | single |
| T-02 | development | gate via plan_file (C-07), board + doctor engine-aware | AC2, AC4 | single |
| T-03 | docs | skills sections, docs/engines, README, AGENTS, D17 | AC5 | single |
| T-04 | configuration | end-to-end on a generated project; sync; checks ×3 | AC6 | single |

## Test plan
| AC | Test |
|---|---|
| AC1 | `make new … ENGINE=openspec` → keys, schema, config, templates present; `openspec instructions tasks` carries the Execution text |
| AC2 | gate payload: DRAFT blocked, APPROVED allowed |
| AC3 | `make epe-new SLUG=add-authors` → folder + `.epe/active` |
| AC4 | `make board` renders the change; doctor shows engine; tdd-check later with the lab |
| AC5 | skills-check green; docs exist |
| AC6 | checks ×3 |

## Gate that closes the work
The end-to-end run on the scratch project green.
