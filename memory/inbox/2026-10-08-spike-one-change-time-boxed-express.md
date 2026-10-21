---
date: 2026-10-08
status: open
---

Spike, one change, time-boxed: express the EPE change layer as a forked OpenSpec schema (`openspec schema fork` + our templates as artifacts: story→proposal+delta specs, exploration, plan→design, tasks, evidence, validation) in a scratch development project and measure: do `status`/`instructions`/`validate`/`archive` replace `epe-next`/`brief`/`epe-check`/`epe-archive`? does `gate-plan` port in <50 lines over `openspec/changes/<id>/`? what breaks for the content flavor? Decide with those numbers whether `harness.json → changes.engine: openspec` (development) replaces building the two rows above. Saúl's question: lean on OpenSpec (known, maintained) instead of custom tooling

**Why it matters:** D8 already says the harness is not an SDD framework and combines with OpenSpec; the two rows above would duplicate what OpenSpec ships

**Status:** open
