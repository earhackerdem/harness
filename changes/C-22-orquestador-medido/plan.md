# Plan — C-22-orquestador-medido

Status: APPROVED
Approved: 2026-11-02, by delegation of Saúl Pérez (author): «Corre `/epe-autopilot` de punta a punta y sin pausas» (orchestrator's
brief for C-22).

## Goal
Six measured frictions of the orchestrator closed, each with its case in `check.sh` red on 0.5.0 and green here.

## What gets touched
- `.claude/hooks/guard-commands.py`: `merge_onto_protected(cmd, cfg, cwd)` walks the command's segments, tracks `cd`, `git -C`,
  `checkout`/`switch`, and for `git merge` / `git pull` reads the branch they would move; protected = `protected_branches`
  (already holding the `branch_flow` stages, `_config.load`) or a `<protected>/…` name, like the push rule. Blocks (supervised)
  or warns (autonomous), through `evaluate`.
- `scripts/orchestrate.sh`: `deny` without `git merge *`; `run=<epoch>` written at launch and resume, `silent_for` from
  `max(mtime, run)`; `finish_checkout` (end of `_run` and `stop`): if the branch changed and the tree is clean, `git switch` to
  `branch_start` and record `branch_restored=`; `resume` switches a restored checkout back to `branch_end` before spawning.
- `scripts/orchestrate-progress.py`: «put back on <b>» when `branch_restored` is set; the warning only otherwise.
- `scripts/checks.py` + `make checks [LIST=1] [ONLY=…]`.
- Docs: epe-orchestrator SKILL.md and brief.md, CLAUDE.md hook row, AGENTS.md map, `changes/README.md` (the `Usage:` line),
  `changes/C-17-orquestador-headless/check.sh:45` (citer), VERSION, harness.json, changelog.d, meta-improvement, journal, the two
  deferred closed entries (a resolution line).

## What does NOT get touched
Push rules, `gh` rules, `blocked_commands` translation, `branch-flow.py`, `track.py`, the other checks (beyond C-17's citer line).

## Decision affected
None in `memory/decisions/`. Two closed verdicts (deferred) get resolved, not contradicted.

## Tests — one per criterion (all in `changes/C-22-orquestador-medido/check.sh <harness root>`)
| AC | Test |
|---|---|
| AC1 | deny output greps + `guard-commands` payloads in a fixture repo with branches `main`, `release/1.2`, `staging`, `improve/x`, and a second worktree on `main` |
| AC2 | fake `claude` (hang), jsonl `touch`ed 10 h back, `resume` then `wait` |
| AC3 | fake `claude` that switches branch (clean / dirty), meta + `progress`, then `resume` recording its branch |
| AC4 | `checks.py` on a fixture repo (pass, fail, no Usage, hooks arg) + `--list` on this repo |
| AC5 | greps over brief.md and SKILL.md |
| AC6 | greps over AGENTS.md map lines |
| AC7 | version ≥ 0.5.1, changelog, meta-improvement applied, docs greps |

## Gate
`bash changes/C-22-orquestador-medido/check.sh .` exit 0, then `make checks` exit 0 (every neighbour green), `make
validation-check` ready, `make doctor`.

## Tasks
1. validation cases (`STAGE=cases`), commit `test(C-22): validation cases`.
2. `check.sh` red on 0.5.0, commit `test(C-22): …`.
3. green: hook, orchestrate, progress, checks.py + recipe, docs, version.
4. real pass: validation cases run (including one real `claude -p` child on haiku with a small budget), evidence, PR.
5. review (one round, three finders), apply, close.
