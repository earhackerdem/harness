## C-05: A board rendered from the change folders

**Origin:** Saúl Pérez (author), 2026-10-08: a graphical interface to see the tasks being executed, without Jira; research in `memory/research.md#gui`; tier 1 approved ("procede").

**Triage:** change — new script, Makefile targets, docs; no gate touched (2026-10-08)

### Story

As someone following a harness project (the author, a teammate, or a non-dev stakeholder),
I want `make board` to render the state of every change folder as a kanban I can open in a browser or paste as text,
so that "what is being worked on" is visible from the repo itself, with no second system to keep in sync.

### Acceptance criteria

**AC1 — Columns come from the files, not from a status field**
Given the change folders under `changes_dir`,
When `make board` runs,
Then each change lands in exactly one column by what exists: Backlog (story only) · Exploring (exploration, no plan) · Planning (plan not APPROVED) · Executing (plan APPROVED, tasks not all ticked) · Validating (all tasks ticked, evidence and validation present) · Done (under `_archive/`); the active change (`.epe/active`) is marked.

**AC2 — Each card shows the facts a reader needs**
Given a change folder,
When its card is rendered,
Then it shows slug, story title, `Triage:` and `Origin:` lines when present, number of acceptance criteria, tasks done/total with a bar, which of the six files exist, plan status and approver, and the Execution tags found in tasks.

**AC3 — Two outputs, zero dependencies**
Given a repo with the harness,
When `make board` runs,
Then it prints a markdown table to the terminal and writes a self-contained `.harness/board.html` (no CDN, no network, light and dark), git-ignored; `make board-serve` serves it on 127.0.0.1 only; Python stdlib only.

**AC4 — Works on an empty project and on this repo**
Given a freshly generated project and this repo,
When `make board` runs,
Then the empty project renders a board with zero cards and a hint, and this repo renders its five changes in the right columns.

**AC5 — Everything stays green**
Given the three repos,
When `make doctor` and `make skills-check` run,
Then green; the content projects receive the script, targets and docs.
