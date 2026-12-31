---
id: D11
date: 2026-10-08
status: accepted
---

## D11 — Tests and implementation by different agents, with a barrier the hooks enforce and git verifies
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez (author) ("procede", after clarifying the three principles: the barrier, deterministic enforcement, parallel only with a written contract)
- **Decision:** in the development flavor the plan decides, per ticket, how it is executed: `single`, `test→impl`
  (default for code with a test) or `parallel` (only with a filled **Interface contract** and disjoint files, each role
  in its own worktree). `test→impl` runs a `tester` agent (criteria + contract → failing tests, committed as
  `test(<slug>): red for ACn`) and then an `implementer` agent (makes them pass without touching them). The barrier is
  role × path: `guard-tests.py` blocks (supervised) or warns (autonomous) an implementer on `harness.json → tests`
  paths and a tester on other `code`, using the subagent's `agent_type` or `HARNESS_ROLE`; `make tdd-check` verifies by
  git that a `test:` commit exists and the test paths have no diff since. The orchestrator re-runs red and green
  itself and never edits tests to pass them; a wrong test goes back to the tester.
- **Why:** OpenSpec and our `/epe-3-execute` left subagent use to chance. Two agents only pay off through the
  information barrier (tests from criteria, not from code; no passing by weakening), and a barrier in prose gets
  skipped, so it is a hook plus a git check. Parallel without a contract produces tests against an interface nobody
  built.
- **Discarded:** a `.epe/role` marker (constrains the orchestrator too, breaks with two roles in parallel);
  `disallowedTools` per path (does not exist: it removes whole tools); Claude's `Workflow` tool (Claude-only, the rule
  must hold in every IDE). Content flavor untouched: its pair is writer and `cold-reader`.
- **Cost accepted:** two subagents per task double the tokens; `single` is the default for config and docs, and the
  decision lives in the approved plan, not in the moment.
- **Change:** `changes/C-02-tester-implementer/`.
- **Relaxed by D19** (2026-11-02): in the mvp lane, a change stamped `**Track:** mvp` runs `single` with red before green
  deferred (`make tdd-check` says SKIPPED) until a person passes the MVP gate; its debt is listed in `product/debt.md`.
- **Tightened by C-35** (2026-12-21): `make tdd-check` judges the history, not only the newest red: a `test:` commit
  that touches implementation fails, and after the first red any commit that modifies or deletes an existing test (or a
  `harness.json → test_config` file) fails unless the change's `evidence.md` cites its short sha. It also runs in CI
  (`harness-gates`), so «red before green» no longer rests on the orchestrator's word.
