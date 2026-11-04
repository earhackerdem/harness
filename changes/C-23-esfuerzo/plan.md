# Plan — C-23-esfuerzo

Status: APPROVED
Approved: 2026-11-04, by delegation of Saúl Pérez (author): «Corre `/epe-autopilot` de punta a punta para este cambio del harness
madre … Saúl Pérez (arquitecto) delega las compuertas intermedias».

## Goal
The effort level becomes part of the economy profile, of the headless launcher and of the clicks agent, with the measurements in the
docs; each point has its case in `check.sh`, red on 0.5.1 and green here.

## What gets touched
- `scripts/model-profile.py`: `ECONOMY` + `effortLevel: medium`; `WARN` + `CLAUDE_CODE_EFFORT_LEVEL`; `show` prints `effortLevel:` and
  `effort in effect:` (`effort_in_effect(root_data, env, home)`); the written-line names the effort. `HOME` read through
  `os.path.expanduser` so tests use a fake one. `--root` as today.
- `.claude/agents/browser-runner.md`: `effort: low`.
- `scripts/orchestrate.sh`: `ORCH_EFFORT` validated by a `case` at the top of `launch` (exit 2 before any file), `effort=` in the
  meta, `--effort` in `run_child`, header line; `brief_of` passes the `5h window` line.
- `scripts/orchestrate-progress.py`: first/last `five_hour.utilization` of this run → `5h window: 13% → 21%`.
- `docs/models.md`: effort section, `show` line, headless line, clicks-agent paragraph; `memory/research/models-and-cost.md`: same facts.
- `epe-orchestrator` SKILL.md + brief.md; `AGENTS.md` repo map and `CLAUDE.md` only if they describe the changed behaviour.
- Release: `VERSION`, `harness.json`, `changelog.d/2026-11-04-effort.md`, `memory/meta-improvements/`, journal, `changes/C-23-esfuerzo/`
  evidence + validation.

## What does NOT get touched
`epe-4-review` (finders/validators stay at the default: T1 showed no gain from `high`), Odoo anything, `~/.claude/*`, `guard-commands`,
the deny list, `checks.py`, the other agents' frontmatter, other checks (C-19/C-17 asserts stay as they are).

## Decisions affected
None in `memory/decisions/`; `memory/closed/` has no verdict on effort (grep 2026-11-04). The «Haiku in `browser-runner`» choice of C-19
is kept, and gets its effort.

## Tests: one per criterion (`changes/C-23-esfuerzo/check.sh`, `# Usage: check.sh <harness root>`)
AC1 fake root + fake HOME, `env -u` of every `ORCH_*`/`ANTHROPIC_MODEL`/`CLAUDE_CODE_EFFORT_LEVEL`; AC2 frontmatter parse; AC3 fake
`claude` recording argv, synthetic jsonl for the window; AC4–AC6 `grep` of the docs and files; AC7 `git diff` of the branch against
`origin/main`. No network, no real `claude`, `/bin/bash` 3.2.

## Tickets (order)
1. story/exploration/plan; 2. `check.sh` red, own `test:` commit; 3. model-profile; 4. browser-runner; 5. orchestrate + progress;
6. docs + skill + brief + research; 7. release files; 8. real pass (`claude -p "/effort status"` vs `show`; a fake child) →
`validation.md`, `evidence.md`; 9. PR; 10. one review round; 11. apply; 12. archive-as-close commit.

## Gate that closes the work
`make checks` (14 checks, 0 WRONG, 0 failed) with `ORCH_*` unset, `make validation-check` ready, client-name grep = 0, branch pushed,
tree clean.
