---
date: 2026-11-02
status: applied
---

From odoo-harness (Saúl Pérez): a dev → staging → main flow for any stack, configured in `harness.json → branch_flow`

**Why:** Saúl Pérez asked (2026-11-02) «Hacer seguir el flujo sugerido por Atlassian de Dev -> Staging -> Main … Quiero que
funcione para cualquier stack y no solo para Odoo … Creo que se resuelve con infra del harness más skills». The harness knew one
branch per task with a PR to the default branch; odoo-harness's client repos keep three long-lived branches (`<version>`,
`stage`, `main`) and nothing told a change PR where to go or what had to pass before staging and production. The primary sources
(`memory/research/branch-flows.md`) prefer fewer branches, so the flow is opt-in; for projects that have three, promotions are PRs
of the exact tested branch, with a gate each, and the hotfix comes back down by PRs from main. Pointed at Atlassian's Gitflow
tutorial and shown both, Saúl decided: «entonces toma el flujo de main, staging y dev, y toma lo mejor de GitFlow». So one flow, with
Gitflow's version tag, its hotfix with a mandatory back-merge, and its branch names.

**Where it lives:** 0.4.9, `harness.json → branch_flow` (read by `.claude/hooks/_config.py`: `flow`, `change_base`, `base_refs`),
`scripts/branch-flow.py` (`base`, `status`, `promote`, `hotfix`, `backmerge`, `tag`), `make flow · promote · hotfix · backmerge · tag`,
`scripts/check-prs.py`, `scripts/orchestrate.sh`, `scripts/tdd-check.py`, `scripts/worktrees.py`, `scripts/install-hooks.sh`,
`.claude/hooks/session-guard.py`, `.claude/hooks/check-journal.py`, `.agents/skills/promote/`, epe-3-execute, epe-autopilot,
epe-orchestrator (+ brief), `docs/branch-flow.md`, docs/epe-cycle.md, AGENTS.md, skills README,
`changes/C-20-flujo-dev-staging-main/`. In odoo-harness, `make harness-update` brings it; then its `harness.json` sets
`"branch_flow": {"dev": "<version>", "staging": "stage", "main": "main", "checks": [...]}`.
