---
date: 2026-11-01
state: deferred
anchor: journal: 2026-11-01 · C-17 epe-orchestrator
---
C-17 review: the AGENTS.md repo map's `Makefile recipes:` line does not list the new `orchestrate` recipe

**Verdict and why:** deferred. C-18 (in parallel, 0.4.7) edits that same line to add `validation-check`. Touching it here
guarantees a merge conflict in AGENTS.md for a one-word gain. `make` alone already lists the recipe, and the skill table
row in AGENTS.md names `scripts/orchestrate.sh`. Add `orchestrate` to that line after both PRs merge.

**Done:** `orchestrate` is on the line since 0.4.8; C-22 (0.5.1) checks it with the rest of the map (AC6).
