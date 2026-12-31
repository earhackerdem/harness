# Plan — C-37-etapa-pre-lanzamiento

Status: APPROVED
Date: 2026-12-30 · Approved by: Saúl Pérez (author) on 2026-12-30, por chat: «plan aprobado»
Screens: none — the harness has no screens

## Goal
The agent fixes original migrations when the database is disposable and cannot rewrite or destroy when it is not.

## Scope / Out of scope
- In: the `database` key, the session line, two blocks, the commit check, skill and docs text, 0.8.0.
- Out: API compatibility, GlobalHealth's migrations, any guard inside an application.

## Design
- Declared, never deduced. No `database` key = today's behaviour. Key without a valid `stage` = `persistent`, said aloud.
- `gate-plan.py` and `precommit-gate.py`: in `persistent`, a file under `database.migrations` that exists in the base
  branch is not modified or deleted. Both profiles.
- `guard-commands.py`: in `persistent`, the destructive database commands of AC4. Both profiles. A project adds its own
  with `blocked_commands`.
- `_config.load`: a session that started `persistent` stays `persistent`. `precommit-gate.py`, inside an agent session,
  refuses a commit that turns `persistent` into anything else.

## Interface contract
`_config.database(cfg) -> (stage "disposable"|"persistent"|"", migrations: list, warning)`.

## Files to touch and citer inventory
| File | What changes | Who cites it |
|---|---|---|
| `.claude/hooks/_config.py`, `profile.py`, `gate-plan.py`, `guard-commands.py` | helper, line, blocks | CLAUDE.md (hook table) |
| `scripts/precommit-gate.py` | migration and declaration checks | Makefile |
| `.agents/skills/epe-1…4`, `epe-autopilot` | the rule per stage | AGENTS.md |
| `AGENTS.md`, `CLAUDE.md`, `docs/database-stage.md` (new) | instructions | projects via update |
| `VERSION`, `harness.json`, `changelog.d/`, `memory/meta-improvements/` | 0.8.0 and verdict | `harness-update` |

## Affected decisions in `memory/decisions/`
D4: this is a second case where `autonomous` blocks (after the mock gate).

## Tickets
| ID | Type | Description | AC | Execution |
|---|---|---|---|---|
| T1 | development | helper, session line, snapshot | AC1, AC2, AC5 | single |
| T2 | development | migration and command blocks, commit checks | AC3–AC5 | single |
| T3 | docs | skills, AGENTS, CLAUDE, docs, 0.8.0 | AC6 | single |

## Test plan (one row per AC)
| AC | Test |
|---|---|
| AC1–AC5 | `changes/C-37-*/check.sh`: real hooks fed payloads in a temp repo, both profiles |
| AC6 | `check.sh` greps the named files; `make skills-check` |

## Risks and regressions
- Command matching misses other spellings (SQL inside quotes, a script that drops the database). It is a net, not a wall.
- A project left `disposable` after real data arrives: the session line says the stage at every start.

## Gate that closes the work
`check.sh` of C-37, `make checks` (C-12 already fails on main), `make doctor`, `make skills-check`, PR CI.
