---
date: 2026-11-02
state: deferred
anchor: journal: 2026-11-02 · C-20 branch flow dev → staging → main
---
C-20 review: the AGENTS.md repo map does not list `branch_flow` (harness.json line), the `flow · promote · hotfix · backmerge` recipes (Makefile line) or the `promote` skill (skills line)

**Verdict and why:** deferred. C-19 (in parallel, 0.4.8) edits the same map lines; `git merge-tree` showed the conflict. The Git
flow bullet and the skill table in AGENTS.md name all of it, and `make` lists the recipes. Add them to the map once C-19 and C-20
are merged, together with C-17's `orchestrate` row (its own closed entry).

**Done:** 2026-11-02, C-22 (0.5.1): the three map lines name `branch_flow`, the recipes and the `promote` and `track` skills.
