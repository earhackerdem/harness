---
date: 2026-11-04
status: applied
---

From Saúl Pérez: the effort level is a factor the model profile ignored; it goes into the profile, the launcher and the clicks agent (C-23, 0.5.2)

**Why:** measured 2026-11-04, not imagined. Under `economy` a session still ran at the person's own `effortLevel` — `high` on the
author's machine, while the models' default is `medium` — and so did every headless child. T1 (a review, Sonnet, n = 2): `low`,
`medium` and `high` found the same 6 seeded defects, `high` with more noise and 50 % more tokens. T2 (clicks, Haiku, n = 2): `low` and
`medium` 5/5, `low` 24 % cheaper in tokens and 35 % faster. A full EPE cycle at `medium`: 13 criteria, real review findings, 6 suites
green, 11.83 USD. Saúl asked to test whether it was worth a meta-improvement; it is.

**Where it lives:** 0.5.2, C-23 (`changes/C-23-esfuerzo/`): `scripts/model-profile.py` (`effortLevel` in `economy`, `effort in
effect` in `show`, the `CLAUDE_CODE_EFFORT_LEVEL` warning), `.claude/agents/browser-runner.md` (`effort: low`),
`scripts/orchestrate.sh` (`ORCH_EFFORT`), `scripts/orchestrate-progress.py` (`5h window`), `docs/models.md`,
`memory/research/models-and-cost.md`, `.agents/skills/epe-orchestrator/` (SKILL.md, brief.md), CLAUDE.md. Projects get it with
`make harness-update`.

**Left as it was, on purpose:** no `effort:` on `epe-4-review`'s finders and validators (T1 showed no gain from `high` over `medium`,
and `medium` is already the default), nothing in anyone's `~/.claude/settings.json`.
