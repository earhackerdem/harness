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
