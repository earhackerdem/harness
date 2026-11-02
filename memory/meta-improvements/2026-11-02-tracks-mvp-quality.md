---
date: 2026-11-02
status: applied
---

From Saúl Pérez: two lanes a project picks, mvp (tests deferred out loud until a person approves the MVP) and quality (the full
cycle with dev → staging → main), for any stack, with boring technology first

**Why:** «el harness tal cual está para Odoo podría ser útil para otros stacks, podemos tener 2 estrategias distintas» (Saúl
Pérez, 2026-11-02). Until 0.4.7 an MVP had two options, both bad: run every test gate, or stop running them and say nothing.
The second is the one people take under pressure, and nothing recorded it.

**Where it lives:** 0.5.0, C-21 (`changes/C-21-carriles-mvp-y-calidad/`): `.claude/hooks/_track.py`, `scripts/track.py` (`make
track`, `make track-check`), `scripts/design-prompt.py` (`make design-prompt`), the lane in `tdd-check`, `validation-check`,
`epe-new.sh` and the SessionStart line; skill `track`; lane lines in triage, product-discovery, product-prd (+ template),
product-tech-brief (+ template), epe-2-plan, epe-3-execute, epe-autopilot; `docs/tracks.md`; D19; `memory/research/tracks.md`.
Projects get it with `make harness-update` and pick a lane in their `harness.json`.
