---
date: 2026-10-08
status: done
---

A graphical interface for the harness (Saúl's idea): research in `research.md#gui`. Proposed tiers: (1) `make board`: a static board rendered from `changes/*/` (story, phase files present, tasks ticked, Execution, evidence status) served locally or published as a page, zero new state; (2) live monitor: one PostToolUse/Stop hook appending to a git-ignored `.harness/events.jsonl` plus a stdlib server streaming to the board; (3) a non-dev driving the harness: not built here, use claude.ai/code shared sessions (hooks and agents of the repo apply) or a runtime product on top.

**Why it matters:** Jira only buys an outsider's visibility; (1) gives that from the repo itself; Vibe Kanban sunsetting shows the runtime tier churns

**Status:** ✅ done (tier 1): D14, C-05 `make board` / `make board-serve`, docs/board.md. Tier 2 (live monitor) stays an idea until the board is used; tier 3 not built
