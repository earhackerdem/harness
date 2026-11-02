---
date: 2026-11-02
status: applied
---

From odoo-harness (Saúl Pérez): an optional, measured model profile; Haiku only for clicks; a headless child never ends its turn
waiting; the real report and the real cost of each run

**Why:** odoo-harness ran the same client case three ways on 2026-11-01 (n = 1 per arm): Opus everywhere 19.54 USD; Sonnet + Opus
advisor + Haiku forced on every subagent 6.32 USD (−68 %), the same 51.8 M tokens and fewer scenarios verified (3 against 7);
Opus + Haiku forced 9.04 USD. Saúl Pérez (author) asked on 2026-11-02 for «un perfil opcional con Sonnet de principal y Opus de
asesor, y Haiku solo en los agentes de clics … sin forzarlo en todos», the targeted variant measured before it is recommended,
and the rule that saved the experiment: the first run closed with 1 of 5 stories because the child ended its turn «waiting» for
a subagent that had already returned. Its proposals there: `2026-11-01-perfil-de-modelos-medido.md` and
`2026-11-01-orchestrate-progress-tras-resume.md` (`progress --final` after a `resume`, the cost per run).

**Where it lives:** 0.4.8, `scripts/model-profile.py` + `make model-profile`, `.claude/agents/browser-runner.md`,
`epe-3-execute`, `epe-5-apply`, `epe-autopilot`, `docs/validation.md`, `epe-orchestrator` (SKILL.md, brief.md),
`scripts/orchestrate.sh` (`ORCH_ADVISOR`), `scripts/orchestrate-progress.py`, `docs/models.md`,
`memory/research/models-and-cost.md`, `.claude/hooks/guard-tests.py` (the `browser-runner` fence),
`changes/C-19-perfil-de-modelos/`. One difference from the proposal: «if the last result is short, show the one before» failed
on child F, whose previous result was short too; the rule is «from the first result that reads like a report (more than 3 lines,
or BLOCKED), every later one marked». **Still open:** the targeted variant and the Pro plan's weight per model; odoo-harness
measures them and the number comes back with an update. odoo-harness's two entries turn `applied` in the `make harness-update`
PR that brings 0.4.8.
