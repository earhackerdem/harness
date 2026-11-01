---
date: 2026-11-01
state: deferred
anchor: journal: 2026-11-01 · C-17 epe-orchestrator
---
C-17 review: the `epe-orchestrator` entry in `harness.json → skill_hints` lives only in the mother; `make new` does not seed
it in new projects

**Verdict and why:** deferred. This is pre-existing behaviour, and `epe-autopilot`'s hint (C-14) is in the same state.
`harness.json` belongs to the project, so `harness-update` does not overwrite it. Seeding hints belongs to
`new-project.sh` and to `harness-update`, for every hint at once, not to this change. The skill still loads by its
description and by `/epe-orchestrator`.
