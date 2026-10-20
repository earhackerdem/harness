## C-02: Tests and implementation by different agents, with a deterministic information barrier

**Origin:** a conversation with Saúl Pérez (author) on 2026-10-08, after C-01: "OpenSpec leaves it to luck whether a task runs with subagents; a rule of this harness is that everything ships with tests, so for each task one agent should own the tests and another the implementation".

### Story

As the author of a development-flavor project using this harness,
I want each task that touches `code` to be executed by a tester agent (tests only) and an implementer agent (implementation only), in sequence by default and in parallel only when the plan fixes the interface,
so that tests are written from the criteria and not from the implementation, and the implementation cannot pass by weakening the tests.

### Description

Today `/epe-3-execute` is written in the singular ("implement, run the test, tick"). Whether subagents are used, and
how, is decided in the moment by the agent. The value of splitting roles is not the headcount: it is the
**information barrier**. A tester that sees the implementation writes tests that pass by construction; an implementer
that can edit the tests makes them pass by weakening them. Saúl asked for (1) that barrier, (2) a deterministic
enforcement rather than a prose rule, and (3) parallelism only when a written contract makes it safe.

### Acceptance criteria

**AC1 — The plan decides the execution strategy per task**
Given a development-flavor change with an approved plan,
When `/epe-2-plan` writes `plan.md` and `tasks.md`,
Then every task carries an `Execution` value among `single`, `test→impl` or `parallel`, a task that touches `code` and has a criterion with a test defaults to `test→impl`, and `parallel` is only allowed when the plan's **Interface contract** section is filled for the files those tasks share.

**AC2 — The implementer cannot edit tests; the tester cannot edit implementation**
Given `harness.json` → `tests` lists the test paths and a subagent runs with `agent_type` `implementer` (Claude Code) or `HARNESS_ROLE=implementer` (other harnesses),
When it tries to Edit or Write a path under `tests`,
Then the `guard-tests.py` hook blocks it in the supervised profile and warns in the autonomous one, with the reason; symmetrically, a `tester` is blocked on `code` paths that are not tests. Without a role, the hook is silent.

**AC3 — Red before green, verified by git, not by memory**
Given a task executed as `test→impl`,
When the tester finishes,
Then the tests are committed with the `test:` prefix after a run that **fails** (the red run's numbers go to `evidence.md`), and when the implementer finishes `make tdd-check` reports that the test paths have no changes since that `test:` commit and that the commit exists; a non-empty diff or a missing red commit is a failure.

**AC4 — Roles are defined once and briefed explicitly**
Given the harness repo,
When `/epe-3-execute` runs a `test→impl` task,
Then it spawns `.claude/agents/tester.md` and `.claude/agents/implementer.md` with a brief that names the story criteria, the interface contract, the test paths and the run command, and the orchestrator itself re-runs red and green (truly green) before ticking the task; after three failed implementer attempts it stops and reports instead of touching the tests.

**AC5 — Nothing changes for the content flavor or for small work**
Given a content-flavor project or a task marked `single`,
When the cycle runs,
Then no tester/implementer split is required, the hook stays silent (no `tests` paths, no role), and `make doctor` and `make skills-check` stay green in the three repos.

### Notes

- Out of scope: restructuring the repo into core + flavor packs (proposed the same day; stays in `inbox.md` with its measurement until Saúl decides).
- Out of scope: hooks running inside Cursor subagents (Cursor has no pre-edit event; the git check covers it).
- Verified on 2026-10-08 in the Claude Code docs: project hooks fire inside subagents and the payload carries `agent_id` and `agent_type`; `disallowedTools` cannot restrict by path, the documented workaround is a PreToolUse hook (https://code.claude.com/docs/en/hooks, https://code.claude.com/docs/en/sub-agents).
