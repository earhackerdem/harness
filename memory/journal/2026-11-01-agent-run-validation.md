# 2026-11-01 · C-18 the agent runs validation.md before the human

Saúl Pérez (author) noticed that what came from GlobalHealth only half arrived: the agent walks the surface freely, but nobody runs
the cases of `validation.md` one by one, there is no setup step, and edge cases are a loose list. He asked for Playwright-run
cases, setup commands run first (`just up`, `just ramas-ui`), and minimal cases that force errors. Claude (Opus 5.5), delegated via
`/epe-autopilot` from a headless orchestrator, added `## Setup` and a per-criterion cases table to the development template, and
`scripts/validation-check.py` + `make validation-check`: every story criterion has its cases, one happy, each of six categories
(boundary, invalid, zero-many, interruption, permission, dependency) a case or a reason, every case a result with its artifact, and
no `Expected` changed after it was committed (git, renames followed). Hooked in epe-3-execute (cases before the code with
`STAGE=cases`; Final verification runs them), epe-5-apply, epe-autopilot and the review's DoD. Sources re-verified 2026-11-01 in
`memory/research/edge-cases.md` (four corrections to the first pass). Check 65 wrong → 68/68; C-18's own validation run found a
defect (a reason with «;»), fixed red → green. On odoo-harness's archived validations the gate reports 6, 29 and 36 problems.
Version 0.4.7. Debt: the friction of filling it is unmeasured until odoo-harness PR #37's run.

Review (one round, three finders, the agent as gate by Saúl's delegation): ~22 findings after dedupe, red first (32 wrong), all
reproducible ones applied → 114/114. The two high ones: a committed case could vanish (now `Removed: <id> — <reason>`), and the
summary claimed «every one run by the agent», which the gate cannot know. Also: evidence must be a file that reaches the PR,
history by slug survives an archive that rewrites the file, pytest-playwright needs Python ≥ 3.10 on PyPI. C-18's own
`permission — no roles` excuse hid a traceback on an unreadable file: the method's own rule (try it, don't excuse it) caught the
author. Two deferred to `memory/closed/` (Playwright report cross-check, adopt-mode doc paths). C-18 did not follow the «cases
before the first red» rule it introduces (it did not exist yet): declared in evidence.md.

Resumed the same day with the method's first real run (odoo-harness PR #37, another session): 11/11 cases, 39 break cases, 51
ok · 0 NO · 7 obs, 4 real defects red → green, two of them seen only in screenshots; its `validation.md` lacked a fixture, a
data glossary, masking and exact expecteds, and its first NOs were the script's. Folded in as AC7: `Fixture:` and `Masking:`
gated in Setup, a warning for an `Expected` with no datum, `Data:` and a smoke run in template, docs and epe-3 (15 wrong →
131/131); one validator over that small diff found 6 more (13 wrong → 144/144). The warning flags 12 of C-18's own 27 older
expecteds: the heuristic is noisy by design (a warning, not a gate). Measurement in `memory/research/edge-cases.md`.
