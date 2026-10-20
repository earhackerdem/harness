# Validation — C-02-tester-implementer

For: Saúl Pérez (author). Where to validate: this repo, a terminal.

## What changes, in one sentence
In development projects, each task can be executed by one agent that writes the tests and another that implements,
and the harness enforces that neither crosses into the other's files.

## Before you start
- `make doctor` green. The scratchpad fake repo is at `…/scratchpad/tdd/repo` if you want to replay the git check.

## Check steps

### AC1 — The plan decides per task
1. Open `.agents/skills/epe-0-new/templates/development/plan.md`.
- [ ] You see an **Interface contract** section and an **Execution** column in Tickets with `single` · `test→impl` · `parallel` explained.

### AC2 — The barrier blocks
1. Run `make hook-test HOOK=guard-tests PAYLOAD_FILE=<scratchpad>/gt-impl-test.json PROFILE=supervised`.
- [ ] You see `BLOCKED … the implementer does not edit tests`.
2. Same with `PROFILE=autonomous`.
- [ ] You see `Warning …` and the edit is not denied.
3. Same with `gt-norole.json`.
- [ ] Nothing is printed (silent).

### AC3 — Red before green by git
1. In the fake repo: `python3 scripts/tdd-check.py --root <scratchpad>/tdd/repo`.
- [ ] `✓ red commit … unchanged since`.
2. Append a line to `tests/test_calc.py` there and run it again.
- [ ] `✗ test paths changed after the red commit` with the diff, exit 1.

### AC4 — Roles exist and are briefed
1. Open `.claude/agents/tester.md`, `.claude/agents/implementer.md` and `/epe-3-execute § Roles`.
- [ ] The tester gets criteria + contract + test paths, not the design; the implementer cannot edit tests; you re-run red and green and commit.

### AC5 — Nothing changes for content
1. `cd ../marca-earhackerdem && make doctor && make skills-check`.
- [ ] Green; `tests=[]: … barrier off`.

## What it does NOT do yet (boundary)
- It has not run inside a real subagent on a project with tests. The first such project is the real exercise.
- Cursor: only the git check.
- The core + flavor packs restructure is **not** done: it is an open inbox row for you to decide.

## How to report a problem
Tell me the AC number and paste the output.
