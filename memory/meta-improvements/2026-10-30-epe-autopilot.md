---
date: 2026-10-30
status: applied
---

From odoo-harness (Saúl Pérez): a skill to ask for the whole cycle in one go

**Why:** seven changes in a row there (PRs #16-#23) ran under "no te frenes / procede como con las tareas anteriores": the agent closed the
gates by delegation, wrote its assumptions, ran one review round as gate and fixer, archived and reported. The behaviour
lived only in the agent's private memory of that machine. Saúl Pérez asked (2026-10-30) for "una metamejora tipo skill para
que pueda pedir de manera rápida que sigas el proceso como en esta sesión". The same day the only failure of the flow was
outside it (stacked PRs merged into their bases), so the skill checks that first.

**Where it lives:** 0.4.3, `.agents/skills/epe-autopilot/`, `changes/C-14-epe-autopilot/`, AGENTS.md, skills README, triage,
docs/epe-cycle.md, `harness.json → skill_hints`.
