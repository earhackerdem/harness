---
date: 2026-10-20
status: done
---

`gate-plan` (and every hook that uses `_config.relative()`) skips files inside a **secondary worktree**: `relative()` measures against `root()`, the MAIN worktree, so `../proj-wt/backend/x.py` comes out `..`-relative → None → "not code" → exit 0. Seen in GlobalHealth while bringing 0.3.1 in from a worktree. Fix candidate: relativize against `git rev-parse --show-toplevel` of the file's worktree while `harness.json`/profile keep coming from the main one; decide where `.epe/active` lives per worktree

**Why it matters:** AGENTS.md recommends worktrees for real parallelism, and that is exactly where the plan gate goes silent

**Status:** ✅ done in 0.3.3 (C-10): paths measured against their own worktree; `.epe/active` per worktree
