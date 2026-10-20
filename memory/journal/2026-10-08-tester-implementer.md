# 2026-10-08 — Tester and implementer: the barrier is a hook and a git check (C-02)

**Who:** Saúl Pérez (author) with Claude.

## Intent
Saúl: OpenSpec leaves it to luck whether a task runs with subagents; since everything here ships with tests, each task
should have one agent for the tests and one for the implementation. Claude's reading, approved by Saúl ("procede",
then clarified as exactly these three): the value is the information barrier, the barrier must be deterministic,
parallel only with a written contract. Saúl also asked whether one harness for software and content is too
ambitious; Claude measured (>90% flavor-neutral) and proposed core + flavor packs instead of two repos; Saúl did
**not** approve that part: it stays in the inbox.

## What was done
- `changes/C-02-tester-implementer/`: story (AC1–AC5), exploration, plan `Status: APPROVED`, tasks, evidence,
  validation. Verified in the Claude Code docs that project hooks fire inside subagents with `agent_type`.
- `harness.json → tests` (prefixes or globs); `_config.is_test()`; `_harness.read()` exposes `agent`, `role()` reads
  `agent_type` or `HARNESS_ROLE`.
- `.claude/hooks/guard-tests.py`: implementer never edits tests, tester never edits other code; block/warn by profile;
  silent without role or with `tests=[]`. Registered in Claude and VS Code settings.
- `scripts/tdd-check.py` + `make tdd-check`: newest `test:` commit since the base, test paths unchanged since.
- Development templates: Interface contract, Execution per ticket, red-before-green evidence table.
- `/epe-2-plan` decides Execution per ticket; `/epe-3-execute § Roles` orchestrates tester → implementer, re-runs red
  and green itself, commits, sends wrong tests back, stops after three attempts; parallel only with contract and own
  worktree.
- Agents `tester.md` and `implementer.md`. Docs, AGENTS, CLAUDE, README. D11. Seeds in `make new` (development:
  four test dirs) and `make adopt` (`[]`). Synced to the two content projects (plus the content `story.md` Origin
  line that C-01 had left unsynced).

## Verification
guard-tests payload matrix 8/8 · tdd-check 8 cases on a fake repo · doctor and skills-check green in the three
repos (14 skills · 0 errors, 12 hooks) · `make new FLAVOR=development` seeds `tests` and the agents · gate-plan and
lint unaffected · dod-checker 13/13 pass over the plan's checklist.

## Declared debt
- Not exercised inside a live subagent on a project with tests: the first development project is the real test.
- `guard-git-add` fired twice on false positives: a broad add aimed at a scratchpad repo (it reads this repo's
  snapshot, not the command's directory) and a heredoc that only mentioned the pattern (inbox).
- Still no commits and no remote in any of the three repos.
