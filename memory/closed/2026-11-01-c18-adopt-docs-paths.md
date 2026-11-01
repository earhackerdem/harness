---
date: 2026-11-01
state: deferred
anchor: journal: 2026-11-01 · C-18 the agent runs validation.md before the human
---
C-18 review: in an adopted repo `harness-sync` places the harness docs under `docs/harness/`, so a skill or template that cites `docs/validation.md` points at a path that does not exist there

**Verdict and why:** deferred. Pre-existing pattern: every skill cites `docs/<x>.md` (e.g. `docs/board.md`, `docs/epe-cycle.md`)
and all of them miss in adopt mode; C-18 adds one more instance, not the problem. The fix belongs to all citers at once (or to
`harness-sync` rewriting the prefix), not to this change. The other half of the finding was fixed in C-18: `docs/validation.md`
and `epe-3-execute` now cite the primary sources inline instead of `memory/research/`, which projects do not receive.
