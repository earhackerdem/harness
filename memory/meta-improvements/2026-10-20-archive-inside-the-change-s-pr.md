---
date: 2026-10-20
status: applied
---

[2026-10-20 · Applied 0.3.2] Archive inside the change's PR (Saúl Pérez, from GlobalHealth): /epe-6-archive was
"after the merge" with no written why. In GlobalHealth 2 of 12 PRs were archive-only, one needed a cherry-pick and
a rebase, and while they waited `main` had the new code with the old specs. Now the archive is the last commit of
the same PR (end of /epe-5-apply), `.epe/active` points at the archived folder so validation fixes stay gated-open,
and archiving after the merge remains only as a fallback.
