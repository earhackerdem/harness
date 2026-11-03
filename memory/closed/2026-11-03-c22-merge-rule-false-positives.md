---
date: 2026-11-03
state: frozen
anchor: journal: 2026-11-02 · C-22 the orchestrator, fixed where real runs measured it
---
C-22 review: on a protected branch, `git merge FETCH_HEAD` (after `git fetch origin main`) and `git merge --continue` are refused although they may only sync main with its own remote

**Verdict and why:** rejected as a defect (frozen). The hook cannot tell what `FETCH_HEAD` holds (`git fetch origin feature`
writes it too), nor what an interrupted merge was merging. Refusing costs one retry with a form it can read (`git merge
origin/main`, `git pull --ff-only`), while letting them through could land a feature on main. The third false positive of the
same finding (`git worktree add ../w … && cd ../w && git merge main`, «cannot tell») was fixed: the hook now follows a
worktree created earlier in the same command.
