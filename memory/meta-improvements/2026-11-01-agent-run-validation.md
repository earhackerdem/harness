---
date: 2026-11-01
status: applied
---

From Saúl Pérez's projects (odoo-harness, GlobalHealth): the agent runs every case of `validation.md`, setup first, with cases that
try to break each criterion, and a gate refuses the hand-over otherwise

**Why:** «la validación que dejas para mí como humano es buena y es mi responsabilidad, pero idealmente deberías hacerla el agente
responsable también» (Saúl Pérez, 2026-11-01). The 0.3.1 exploratory pass from GlobalHealth was free-form: no case run one by one,
no setup step, nothing checking each case had a result, and edge cases as a loose list with no minimum per criterion. Bugs found
by a client cost time, money, stress and trust.

**Where it lives:** 0.4.7, C-18 (`changes/C-18-agent-run-validation/`): the development `validation.md` template (`## Setup`,
cases table per criterion), `scripts/validation-check.py` + `make validation-check`, epe-3-execute (cases before the code with
`STAGE=cases`; Final verification runs them), epe-5-apply, epe-autopilot, epe-4-review's DoD, `docs/validation.md`,
`memory/research/edge-cases.md`. Measured by odoo-harness PR #37's first real run (11/11, 39 break cases, 4 real defects,
~30 min) and folded into the same change as AC7: `Fixture:`, `Masking:`, `Data:`, exact expecteds, a smoke run of the script.
