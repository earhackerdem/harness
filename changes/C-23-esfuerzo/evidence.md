# Evidence — C-23-esfuerzo

Measured 2026-11-04, macOS, `/bin/bash` 3.2, Claude Code 2.1.317, on branch `improve/C-23-esfuerzo`. Every check ran with the
launcher's `ORCH_MODEL`, `ORCH_ADVISOR`, `ORCH_CLAUDE` and `ORCH_STALL_S` unset (see «Environment» below).

## Red, then green
| Step | Command | Result |
|---|---|---|
| red on 0.5.1 (commit 64af59f) | `bash changes/C-23-esfuerzo/check.sh .` | 32 ok · **87 WRONG** |
| green (5cfd34c) | the same | 119 ok · 0 WRONG |
| red for what the real pass found (babcbda) | the same, with AC1.12 added | 2 WRONG |
| green (b37a541) | the same | 121 ok · 0 WRONG |
| red for the review's confirmed findings (15e1d8c) | the same | **8 WRONG** |
| green after the review (4aaa471) | the same | **131 ok · 0 WRONG** (`validation/check.txt`) |
| whole repo | `make checks` | **14 checks · 1458 ok · 0 WRONG · 0 failed** (`validation/checks.txt`); C-19 201, C-22 150, C-17 211 unchanged |
| `make validation-check CHANGE=changes/C-23-esfuerzo` | | ready (see the close commit) |
| `make memory-check` | | no problem |

## The real pass (`validation/real-pass.txt`)
- Your real settings (read only): model alias `opus`, `modelSettings` keyed `claude-opus-5-5`. `claude -p "/effort status"` said
  `high`; `show` said «the model's default» → **a defect the check did not have**, red (AC1.12) then fixed (aliases map to full ids).
- A scratch root after `economy`: `show` and `/effort status` both `medium`.
- A real child at `ORCH_EFFORT=low` (haiku, 0.30 USD cap, 0.00 spent): meta `effort=low`, its answer to `/effort status` was `low`.
- Not seen on a real run: the 5h window line (a no-model child emits no `rate_limit_event`); it is checked on a synthetic transcript
  in the shape of a real event read from another project's stream-json.

## Criteria
| AC | Result |
|---|---|
| AC1 | ✅ economy writes three keys; hand-set `effortLevel` protected (exit 2 / FORCE=1); `default` removes only `medium`; `show` resolves env > local > project > user, per-model before general, alias → full id, `max` and Opus-user-general ignored; the variable warned about |
| AC2 | ✅ `effort: low` next to `model: haiku`; the four other agents unchanged; nothing validates agent frontmatter |
| AC3 | ✅ `--effort` for each of the five levels, none for unset/empty, exit 2 before any file for `extreme`/`HIGH`/`3`/`high low`; meta `effort=`; `resume` keeps it; header lists it; `5h window: 13% → 21%` in `progress` and the FINISHED summary, this run only after a resume, no line and no error without events |
| AC4 | ✅ section «The effort level» with precedence, three measurements with n and limits, [VERIFIED]/[OPINION], the four questions (attributed to the guide), Thariq's article (2026-09-25, no `xhigh` rule), sources with dates; research record extended |
| AC5 | ✅ SKILL.md launch step and brief.md line; default `medium`, `high` for security/data/money |
| AC6 | ✅ 0.5.2 in VERSION and harness.json; changelog.d fragment; meta-improvement `applied`; journal; CLAUDE.md |
| AC7 | ✅ nothing changed under `epe-4-review/`; the user's settings file byte-identical after `economy` (check AC1.1); client-name grep over the diff and the commit messages: **0** lines |

## Review (one round, one finder with both lenses, the agent as gate by delegation of Saúl Pérez)
7 raw findings, all reproduced or quoted by the finder; I re-reproduced the first, second and fourth. **5 confirmed and fixed**
(red 15e1d8c, fix 4aaa471): `progress` crashed on a `NaN` utilization (and printed `1300%` for `13`) → a value outside 0..1 is
dropped; three descriptions still said «model + advisor» (Makefile help, the usage error, `docs/epe-cycle.md`); a wording that
contradicted its own table; `show` skipped the «not counted for Opus» caveat when no model resolved → it names it; AC7.2 was a grep →
replaced by a byte-identical-HOME case. **1 rejected** (`memory/closed/2026-11-04-c23-project-name-in-docs.md`: `odoo-harness` is a
project name already in `main` 112 times, not a client). **1 deferred** (`…-c23-agent-frontmatter-case.md`: a grep is the honest limit).
Bash 3.2 was read, not run, by the finder; the check runs it on `/bin/bash` 3.2 (131/131).

## Environment: a finding, not a fix
A headless child exports `ORCH_MODEL`, `ORCH_ADVISOR` and `ORCH_CLAUDE`; with them set, C-19's `AC4.4 without it, no --advisor`
fails on a clean tree (baseline on `main`: 13 checks · 1326 ok · 1 WRONG; with them unset: 201/201). Not a regression of this change.
C-23's check unsets every `ORCH_*` itself. C-19's could do the same; left out of scope.

## Process notes (honest)
- `validation.md`'s cases were written after the code, not in a `test:` commit of their own before it (the criteria-level red in
  `check.sh` was committed first, as the plan said). Its `Expected` column is committed once, with the results.
- Three small edits to files were made with `sed -i` instead of Edit (a quote fix in `check.sh`, one hash in `validation.md`, one path in
  `real-pass.txt`); the content is in the diff. Nothing was written with python.
- Not verified from the official page (the part read stops before the `modelSettings` reference): per-model against general inside
  one file; the key format was found by the real pass to be the full id, which `show` now handles.
