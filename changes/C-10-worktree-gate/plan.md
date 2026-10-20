# Plan — C-10-worktree-gate

Status: APPROVED
Date: 2026-10-20 · Approved by: Saúl Pérez (author) on 2026-10-20 ("Sí, primero", to the proposal "cambio acotado en
el template (`_config.relative`) + harness-update; luego la story")

## Goal
Every hook that uses `_config.relative()` (gate-plan, guard-tests, lint, check-journal, guard-commands) measures a
path against the worktree that holds it, not only against the main one.

## Scope / Out of scope
- In: `_config.py` gets `worktree(path, cwd)` and `relative()` uses it; `gate-plan.py` looks for `.epe/active` and the
  plan in the file's worktree first, then in the main one; `check.sh` in this folder.
- Out: `harness.json` and `profile.env` per worktree (they stay in the main worktree, as `root()` documents);
  the other hooks' own logic.

## Design
`git rev-parse --show-toplevel --git-common-dir` from the file's folder (or its nearest existing parent). A worktree
of this project is one whose common dir is the project's. Cached per folder (`lru_cache`), so a Stop hook that walks
many paths does not spawn one git per path. Discarded: parsing `git worktree list` (one more parse, same answer).

## Test plan
| Criterion | Test |
|---|---|
| AC1 | `check.sh` cases 2, 3 and 4 |
| AC2 | `check.sh` cases 7, 8, 9 and 10 |
| AC3 | `check.sh` cases 1, 5 and 6; `make doctor`; guard-tests payload in a real project |
| AC4 | `check.sh` case 11 |

## Gate that closes it
`bash changes/C-10-worktree-gate/check.sh .claude/hooks` exits 0. The same script against the `main` hooks must
fail (red before green).
