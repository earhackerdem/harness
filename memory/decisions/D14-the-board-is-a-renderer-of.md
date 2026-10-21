---
id: D14
date: 2026-10-08
status: accepted
---

## D14 — The board is a renderer of `changes/`, never a second task system
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez (author) ("procede" to tier 1 of the GUI proposal in `research.md#gui`)
- **Decision:** `make board` renders every change folder as a kanban (terminal markdown and one self-contained HTML in
  the git-ignored `.harness/`), with the column decided by which files exist and whether the plan is approved and the
  tasks ticked. No status field, no database, no network; `make board-serve` binds 127.0.0.1. A non-dev gets visibility
  from the file or the table; Jira is not integrated.
- **Why:** of the three things the market calls "a UI for agents", the viewer is the only one whose state the harness
  already has; the live monitor is deferred until the board is used; the runtime a non-dev drives already exists
  (claude.ai/code, with churn among third-party kanbans: Vibe Kanban sunsetting). Backlog.md's pattern (repo is truth,
  UI renders) is what is taken; its task model is not (it would be a second system next to `changes/`).
- **Discarded:** editing from the board; a JS framework or CDN; adopting Backlog.md wholesale.
- **Change:** `changes/C-05-board/`.
