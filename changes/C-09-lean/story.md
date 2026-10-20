## C-09: Cut the harness's fixed cost per change where the lab measured it

**Origin:** `memory/research.md#lab-blog-controls` (harness ≈ 3× tokens, 2× time of bare Claude Code for the same first change); Saúl Pérez (author): "haz las primeras 2" (2026-10-10).

**Triage:** change — skills, templates, config key, docs; measured with the runner afterwards (2026-10-10)

### Story
As the author of a project on this harness, I want the harness to spend its turns only where they buy something (reading what the story cites, subagents only for tickets big enough to need the barrier), so that a small change costs close to what bare Claude Code costs while the gate, the `test:`-first discipline and the git checks stay.

### Acceptance criteria
**AC1 — Roles only above a size threshold.** Given `harness.json → roles: auto` (default), When `/epe-2-plan` assigns Execution, Then a ticket is `test→impl` only when it covers 3+ criteria or touches 2+ implementation files; smaller code tickets are `single` with red committed as `test:` first; `roles: always` and `never` override.
**AC2 — Explore reads what the story cites.** Given `/epe-1-explore`, When Phase 0 runs, Then it reads decision and closed headings and opens only the cited entries; on an empty `code` tree the coverage matrix is one line per criterion (greenfield shortcut).
**AC3 — Execute reads once.** Given `/epe-3-execute`, When it works through tasks, Then it re-reads only the ticket's lines, not `product/` or `memory/`.
**AC4 — Measured.** Given the runner, When 5 runs of the lean template execute the blog's first change, Then cost and turns are recorded next to the previous 5 (`research.md`); the target is ≤ 2× bare, with compliance still 5/5.
**AC5 — Green and synced.** doctor + skills-check ×3 green; content projects receive the changes.
