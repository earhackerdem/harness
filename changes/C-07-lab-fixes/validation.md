# Validation — C-07-lab-fixes

For: Saúl Pérez (author). Where: this repo, a terminal.

## What changes, in one sentence
The six defects the lab measured are fixed in the template, and one red commit per `test→impl` group is now checked by git.

## Check steps
1. With a dirty tree at session start, run `git commit -m "feat(add-authors): x"` on a branch.
- [ ] Not blocked. `git add -A` still is.
2. `make tdd-check` on a change whose `tasks.md` has two `test→impl` tasks and one `test:` commit.
- [ ] Fails naming "2 group(s) … 1 `test:` commit(s)".
3. Set `"plan_file": "design.md"` in `harness.json` and put `Status: APPROVED` in the active change's `design.md`; edit a `code` file.
- [ ] Allowed without a `plan.md`.
4. Drop a real folder with a `SKILL.md` into `.claude/skills/` (any name not in `.agents/skills/`); `make skills-check`.
- [ ] Listed as foreign, 0 errors.
5. Create `project.mk` with a target; `make <target>`.
- [ ] Runs; `make help` lists it.
6. `make new DEST=/tmp/x …`; `ls /tmp/x`.
- [ ] No `VERSION`, no `CHANGELOG.md`.

## What it does NOT do yet
- The OpenSpec engine option and the `Execution` injection into OpenSpec's tasks template.
- The harness's fixed cost per change (≈ 3×) is measured, not reduced.
