## C-10: The plan gate also covers secondary git worktrees

**Origin:** GlobalHealth, 2026-10-20: bringing harness 0.3.1 in from a `git worktree`, an edit to `backend/` with no
active change passed `gate-plan` in silence. Saúl Pérez (author) chose to fix it before the next story ("Sí,
primero", per AGENTS.md "Harness first").

**Triage:** change, bounded: `_config.py` and `gate-plan.py`, plus a reproducible check.

### Story
As the author of a project on this harness, I want the plan gate, the lint and the test barrier to work the same in a
secondary worktree as in the main one, so that the parallelism AGENTS.md recommends does not switch the gates off.

### Acceptance criteria
**AC1 — Code in a secondary worktree is gated.** Given a project with `code: ["src/"]` and a worktree outside the main
folder, When an edit targets `src/` in that worktree without an approved plan, Then `gate-plan` blocks. This holds
whether the session started in the main worktree or in the secondary one, and also for a new file in a folder that
does not exist yet.
**AC2 — `.epe/active` is per worktree.** Given `.epe/active` in the secondary worktree, When its plan is DRAFT, Then it
blocks; when it is APPROVED, Then it passes. The main worktree is not opened by it. Given only the main worktree's
`.epe/active`, Then its plan is found on the branch of the file's worktree.
**AC3 — Nothing else changes.** Given a non-code file in the worktree or a file outside the project, Then the hooks
pass as before. `harness.json` and the profile are still read from the main worktree.
**AC4 — The other hooks see the worktree.** Given a broken Python file in a secondary worktree, When it is written,
Then `lint.py` reports it.
