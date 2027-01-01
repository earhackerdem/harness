---
date: 2026-12-31
status: applied
---

From Saúl Pérez, in GlobalHealth: a branch piled up 16 commits that only existed on one Mac (a draft plan, a mock and
unrelated memory notes) until they asked why there was no PR.

**Why:** «PR always» was written but nothing checked it, and the PR only appears as the last step of `/epe-3-execute`;
the change had stopped at plan.

**Where it lives:** C-40 (`changes/C-40-rama-sin-pr/`), `check-journal.py`.

**Left open:** only the current branch is looked at; a squash-merged branch whose PR `gh` can't list would be warned once.
