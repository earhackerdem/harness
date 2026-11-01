---
date: 2026-11-01
state: deferred
anchor: journal: 2026-11-01 · C-17 epe-orchestrator
---
C-17 review: two `orchestrate.sh launch` calls in the same checkout at the same instant both start, because the
one-child-per-checkout lock is a read of the `.meta` files, not an atomic lock

**Verdict and why:** deferred. Reproduced by the correctness finder with two launches fired together. An orchestrator
launches its children one tool call at a time, and each launch writes its meta before it returns. An atomic lock
(`mkdir` per checkout) is cheap but adds a stale-lock path to clean up. Reopen if two orchestrators share one `ORCH_DIR`,
or if a launch is ever scripted in a loop.
