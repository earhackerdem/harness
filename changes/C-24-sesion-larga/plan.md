# Plan — C-24-sesion-larga

Status: APPROVED
Approved: 2026-11-04, by delegation of Saúl Pérez (author): «Corre `/epe-autopilot` de punta a punta para este pedido … Saúl Pérez
(arquitecto) delega las compuertas intermedias; fusionar sigue siendo suyo».

## Goal
`notify` tells the agent, from 3 compactions in the current session, to propose `/epe-memory` + `/clear`; the orchestrator skill does the
same for the main session; the skill-cap finding is on record; 0.5.3 released. Each point has its case in `check.sh`, red on 0.5.2.

## What gets touched
- `.claude/hooks/memory-compaction.py`: `LONG_SESSION_COMPACTIONS = 3`; `notify` counts rows of `data["session_id"]` (string, non-empty) before the
  early return; old block unchanged; new line after it; docstring.
- `.agents/skills/epe-orchestrator/SKILL.md` step 7.
- `memory/research/models-and-cost.md`: new dated section.
- `docs/memory.md`, `CLAUDE.md` row; `changes/C-23-esfuerzo/check.sh` AC6.1 (≥ 0.5.2).
- Release: `VERSION`, `harness.json`, `changelog.d/2026-11-04-sesion-larga.md`, `memory/meta-improvements/2026-11-04-sesion-larga.md`
  (`applied`), journal, evidence, validation.

## What does NOT get touched
`mark`/`swept` modes, `last-sweep` semantics, `epe-memory` SKILL, `epe-4-review`, Cursor/GitHub hook wiring, `~/.claude/*`, any derived project,
subagent models, `skillOverrides` in anyone's settings.

## Decisions affected
None in `memory/decisions/`; no `memory/closed/` verdict on this (grep 2026-11-04).

## Tests: one per criterion (`changes/C-24-sesion-larga/check.sh`, `# Usage: check.sh <harness root>`)
AC1 fake HOME + resolved-cwd slug, positive control, 3/2 rows, sweep-after, other session, no/non-string id, garbage input, byte-compare against
`origin/main`'s hook; AC2–AC4 greps; AC5 grep of diff + commit messages for the private names. No network, no model, `/bin/bash` 3.2.

## Tickets
1. story/exploration/plan; 2. `check.sh` red (`test:` commit); 3. hook; 4. skill + research + docs + release; 5. real pass, evidence, validation; 6. PR;
7. one review round; 8. apply; 9. archive as last commit.
