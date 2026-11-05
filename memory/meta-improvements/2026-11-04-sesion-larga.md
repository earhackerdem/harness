---
date: 2026-11-04
status: applied
---

From Saúl Pérez: the long session is the lever of the bill, and the harness should say so and propose a fresh start (C-24, 0.5.3)

**Why:** measured 2026-11-04 in a derived project, not imagined. Of 24 hours' spend (tokens weighted by type), the orchestrating main
session, on Opus with 21 compactions, was 34 %; the children, already on Sonnet, 29.5 % and 9 %. The hook that counts compactions
only said «N without a sweep» and never suggested starting over, and it counted since the last sweep, across sessions. The other
advice in his usage report (switch skills off) was tested and does not save tokens: the skill list fills a fixed ~10k budget.

**Where it lives:** 0.5.3, C-24 (`changes/C-24-sesion-larga/`): `.claude/hooks/memory-compaction.py` (per-session count by `session_id`,
`LONG_SESSION_COMPACTIONS = 3`, an assumption), `.agents/skills/epe-orchestrator/SKILL.md` (close the main session at a report),
`memory/research/models-and-cost.md` (the skill-list cap), `docs/memory.md`, CLAUDE.md. Projects get it with `make harness-update`.

**Left as it was, on purpose:** no `skillOverrides` anywhere (it chooses what is visible, not what is spent), subagent models (C-19), the
`epe-memory` skill, and the sweep notice.
