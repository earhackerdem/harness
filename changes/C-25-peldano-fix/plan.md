# Plan — C-25-peldano-fix

Status: APPROVED
Approved: 2026-11-06, by delegation of Saúl Pérez (author): «has lo de los 3 brazos y lo del peldaño» under the standing authorization to take harness improvements first (push and PR; he merges).

## Goal
Rung **fix** in `/triage` and AGENTS.md, with the recipe the experiment justified; 0.5.4.

## What gets touched
`.agents/skills/triage/SKILL.md`, `AGENTS.md` (one table row), `memory/research/odd-vs-epe-fix.md` (new), `VERSION`, `harness.json`, `changelog.d/`, `memory/meta-improvements/`, `memory/journal/`, this folder.

## What does NOT get touched
`gate-plan.py` and any hook (the supervised path stays on **change**, recorded as open), `epe-*` skills, `epe-autopilot`, the Makefile, `verde-real` (the «0 of 0» finding is recorded, not fixed here), any derived project.

## Decisions affected
None in `memory/decisions/`; no `memory/closed/` verdict on this.

## Tests: one per criterion (`check.sh`, `# Usage: check.sh <harness root>`)
AC1–AC4 greps over the skill and AGENTS.md (positive and negative: the old three-way list is gone from the output block); AC5 recomputes the two quoted figures from the table; AC6 file checks; AC7 the private-name grep as C-24.

## Tickets
1. story, plan; 2. `check.sh` red on 0.5.3; 3. skill, AGENTS.md, note; 4. release files; 5. run `check.sh` and `make checks`, evidence; 6. PR.
