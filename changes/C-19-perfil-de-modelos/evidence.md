# Evidence — C-19-perfil-de-modelos

## Red before green
`check.sh .` on the red commit (`test(C-19)`, 2a95bfb, code of 0.4.7): **92 WRONG, 46 ok**, exit 1 (no profile script or recipe, no
agent, no hand-offs, no turn rule, no `ORCH_ADVISOR`, the old summarizer printing the last result only, no docs, no research,
version 0.4.7). The 46 ok were vacuous or regression guards: AC1 cases that hold when nothing writes the file (exit 2 because the
script did not exist), the agents that keep their models, the AC5 cases the old summarizer already met (no old report after a
resume). The validation run found one defect beyond the table: **AC1.10**, red 044861a + 0f7ebcb (3 WRONG), fixed in eb45f77.

## Green
`/bin/bash check.sh .` on this branch: **201/201 ok**, exit 0 (142 before the review; its red fc771ef: 36 WRONG). Output:
`validation/check.txt`. Neighbours: C-17 **212/212**, C-18 **144/144** (its version line now `≥ 0.4.7`, like C-17's `≥ 0.4.6`),
C-11 35/35, C-14 24/24, C-15 22/22, C-16 38/38, `make skills-check` 18 skills · 0 errors, `make doctor` everything checks out;
the tester/implementer barrier re-checked by hand after the `guard-tests` change. `make validation-check` on C-19: ready, 50
cases over 7 criteria (39 PASS, 11 FIXED).

## Review (one round, three finders: correctness/house, criteria/tests, security/substance; the agent as gate)
18 raw findings, 15 after dedupe: **12 confirmed and fixed** (red fc771ef, fix fd924cf), **2 deferred** and **1 rejected** to
`memory/closed/2026-11-02-c19-*.md`. Confirmed: `--final` let a longer later reply hide the report, and called a 1-turn report
or a short `BLOCKED` «short» (medium) · `browser-runner`'s «never fixes» was prose: now `guard-tests` fences its writes to
`validation/` (medium) · `economy` → `default` lost a hand-set model: `economy` now refuses without `FORCE=1` (medium) · three
more variables and the third-party providers turn the advisor off (medium) · the check never ran `make … MODELS=` (medium,
test) · symlinked local file replaced by a 0600 copy · a submodule or `--separate-git-dir` wrote outside the work tree · the
beyond-table attempts were not rows · docs/validation.md offered the agent to other IDEs · docs stated an opinion as measured
(«same clicks», B1's drop put on Haiku, «beat») and 51 % for +52 % · `/advisor` writes user settings, which the profile outranks
· an absolute home path in the exploration. Deferred: `browser-runner`'s Bash writes (the edit hooks' declared limit); the local
file's documented exceptions and a SIGKILL temp leftover. Rejected: the «BLOCKED» check passing on main (a regression guard).

| AC | Cases | Result |
|---|---|---|
| AC1 | economy keeps other keys · default removes only economy's values (a hand-set `opus` kept and named) · economy refuses a hand-set value without `FORCE=1`, the round trip keeps it · show · twice → byte-identical · no file / no `.claude/` · unknown value, broken JSON, a JSON list, non-UTF-8, two modes, `--root` alone → exit 2, untouched · unwritable `.claude/` → exit 2 (FIXED) · from a worktree → the main checkout's file; a submodule or `--separate-git-dir` → its own work tree · a symlink keeps its target and mode · settings.json and harness.json byte-identical, git clean · ten env warnings (`DO_NOT_TRACK=0` silent) · `make -n model-profile MODELS=economy` / bare | ✅ |
| AC2 | both docs carry 19.54 / 6.32 / 9.04 / −68 % / n = 1 / 51.6 M / 51.8 M / `/usage` · «not measured» next to browser-runner, Pro limit «not known» · four doc URLs dated 2026-11-02 · Sonnet 5.5 pairing, Haiku 4.5 vs 5.5, advisor inherited by subagents, `DISABLE_TELEMETRY`, `_FORCE` | ✅ |
| AC3 | `model: haiku`, tools with Bash and `mcp__claude-in-chrome__*`, no Edit, MultiEdit, NotebookEdit or Agent · `guard-tests` blocks its writes outside `<change>/validation/` (code, validation.md, story, `.claude/`, memory), allows them there and outside the project · a screenshot per step · verdict / fix / product not its job · epe-3-execute, epe-5-apply, docs/validation.md hand it the clicks, the main session writes `Agent result` · other agents' models untouched · explore, plan and review do not route to it | ✅ |
| AC4 | the rule in brief.md and SKILL.md · A0's 1 of 5, 38 min, 11.50 · no watcher of its own · `ORCH_ADVISOR=opus` → `--advisor opus`, nothing without it | ✅ |
| AC5 | F-shaped resume: the 25-line report, then two later replies, marked; no launch report · A0-shaped: the warning · still running, empty result, failed resume · a longer later reply does not hide the report · a 1-turn 30-line report and a 2-line BLOCKED are reports | ✅ |
| AC6 | H-shaped: 244 turns · 71.0 min · 25.35 USD, not 101.40 · F-shaped: 1.56 this run, 8.32 in total · one result: C-17's line unchanged · a counter that resets: the run's own 2.00 · denials of every result | ✅ |
| AC7 | AGENTS.md map (Makefile, agents, docs), CLAUDE.md § Agents, docs/epe-cycle.md, `make help` · 0.4.8 · changelog fragment · meta-improvement applied · skills-check | ✅ |

**On real data** (odoo-harness's transcripts, read-only): F → `29 turns · 9.3 min · 1.56 USD this run (8.32 USD the session in
total)` and `--final` the resumed report plus two later replies; H → `244 turns · 71.1 min · 25.35 USD` (the old line: 61 turns ·
21.2 min); A0 → the «may have ended its turn waiting» warning; B1 → 6.32 USD, the arm's published number.

## What this does not prove
- That Haiku in `browser-runner` verifies as well as the main model: not measured, said in docs/models.md.
- How the profile weighs on a Pro plan: needs `/usage` on a Pro account.
- The cost rule holds on two transcripts of Claude Code 2.1.303; a release that resets the counter falls back to the run's own
  total (AC6.4).
- No real `claude` was launched with `--advisor` (the fake records the flag); odoo-harness's B1 run used it through a wrapper.

## Pre-existing, outside this change
C-10, C-12 and C-13's checks are red on `origin/main` too (6, 6 and 4 WRONG, with or without `HARNESS_PROFILE`), measured in a
throwaway worktree of `origin/main`: `memory/inbox/2026-11-02-old-checks-red-on-main.md`.
