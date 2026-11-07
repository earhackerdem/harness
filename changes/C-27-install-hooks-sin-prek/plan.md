# Plan — C-27-install-hooks-sin-prek

Status: APPROVED
Approved: 2026-11-06, by Saúl Pérez (author): «procede con el install hooks», under the standing authorization to take harness improvements first (push and PR; he merges).

## Goal
`install-hooks.sh` installs `commit-msg` always and `pre-push` only with a prek config; heals the gate it installed before.

## What gets touched
`scripts/install-hooks.sh` (rewritten around the same hook body), `Makefile` (one description), `changes/C-26-rastro-de-commits/check.sh` (version «or later»), release files, this folder.

## What does NOT get touched
The pre-push hook body (same prek call, same `branch-flow.py` base), `commit-trailers.py`, `doctor.sh` (it already warns only about the commit-msg), any derived project.

## Decisions affected
None in `memory/decisions/`; no `memory/closed/` verdict on this.

## Assumption, verified 2026-11-06
The old script aborted before installing anything when `origin/HEAD` was missing (`set -e` + pipefail on the `symbolic-ref | sed` assignment); the new one tolerates it. A prek config is `prek.toml` or `.pre-commit-config.yaml` (the error message prek printed names both).

## Tests: one per criterion (`check.sh`)
Throwaway repos with a local bare remote: no prek (and no origin/HEAD), each config file, config removed, a foreign hook, a worktree, a second run, a real push. Release by grep, public-clean as before. Red against 0.5.5.

## Tickets
1. story, plan; 2. check.sh red; 3. script; 4. release; 5. `make checks`, evidence; 6. PR.
