# 2026-11-04 — C-23: the effort level in the profile, the launcher and the clicks agent

**Who:** Saúl Pérez (author) asked, from tests run in odoo-harness; a headless child of the orchestrator (Claude Sonnet 5.5 with an
Opus advisor, effort medium) ran `/epe-autopilot` under his delegation, in the worktree `.wt-harness-C-23`, branch
`improve/C-23-esfuerzo`, 0.5.1 → 0.5.2.

**Intent:** «verifica si vale la pena meter una metamejora» about the effort; it does. Six points: `economy` writes `effortLevel:
medium` and `show` says what resolves; `browser-runner` at `low`; `ORCH_EFFORT` and the 5-hour window in `orchestrate.sh`; the docs; the
orchestrator skill at `medium` by default; the release.

**What was done:** see `changes/C-23-esfuerzo/` (story, exploration, plan, `check.sh`, evidence, validation).

**Found on the way (a fact for the next session):** a headless child exports `ORCH_MODEL`, `ORCH_ADVISOR` and `ORCH_CLAUDE`, and
C-19's check (`AC4.4 without it, no --advisor`) then fails on a clean tree — an environmental WRONG, not a regression; with the `ORCH_*`
variables unset it is 201/201. C-23's own check unsets them. C-19's check could do the same (not touched here).

**Real pass:** found what the check lacked — `show` said «the model's default» where `/effort status` said `high`: the user's `model`
is an alias and `modelSettings` is keyed by full id. Red, then fixed (aliases map to ids).

**Review (one round, agent as gate by delegation):** 7 raw; 5 confirmed and fixed (red 15e1d8c, fix 4aaa471: `progress` crashed on a
NaN utilization, three stale «model + advisor» descriptions, a caveat, a wording, a weak case), 1 rejected and 1 deferred in
`memory/closed/`. check 131/131; `make checks` 14 checks · 1458 ok · 0 WRONG · 0 failed.

**Assumptions by delegation (vetoable):** see `changes/C-23-esfuerzo/story.md § Notes`.
