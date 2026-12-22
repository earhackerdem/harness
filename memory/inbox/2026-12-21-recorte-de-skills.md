---
date: 2026-12-21
status: open
---

Trim what the skills say about *how to think*, measured (C-35's audit, items S3–S5, left out of C-35 on purpose)

From the adversarial audit of 2026-12-21. The skills total ~18.5k words and AGENTS.md (~200 lines) loads every session; much of it
is rationale («Measured at origin: PR #12, 2.0 M tokens…») inside instructions. The tester's step 0 (equivalence partitioning,
boundaries, decision tables) spells out what current models do when asked for limits and states. `skill-nudge` repeats what skill
descriptions already do. These are opinions until measured. Several archived checks grep the current skill text (e.g. C-25 greps
«0.205 USD» in triage), so a trim moves those lines into `docs/` and updates the checks in the same change.

Next step: one change that measures tokens per session and per review before/after, and keeps compliance (the C-09 method).
