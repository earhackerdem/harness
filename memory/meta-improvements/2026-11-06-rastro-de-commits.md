---
date: 2026-11-06
status: applied
---

From Saúl Pérez: leave a trace in each commit and PR of the harness version, the flow, the agent, the model and the effort (C-26, 0.5.5)

**Why:** after the ODD experiment (C-25) he asked to know «exactamente si un commit añadió un error que no vimos y qué flujo siguió». Checked
2026-11-06: the harness version was already recoverable per commit (`harness.json` at that commit); the flow left nothing when there was no
change folder (the new fix rung, a light flow); model, effort and agent were nowhere in git, though the session transcript has them. Rejected as
the only mechanism: a block the agent fills in the PR body, because a rule that gets skipped is fixed with a gate, and a self-reported model is
the one datum a model can get wrong.

**Where it lives:** 0.5.5, C-26 (`changes/C-26-rastro-de-commits/`): `.claude/hooks/stamp.py`, `scripts/commit-trailers.py`,
`scripts/install-hooks.sh`, `scripts/doctor.sh`, `AGENTS.md`, the PR template. Projects get it with `make harness-update`, then `make install-hooks`
once per clone (doctor says so).

**Left open, on purpose:** Cursor (no transcript in its payload: only `HARNESS_*` env vars); a human commit made within 6 h of an agent
session in the same checkout inherits that session's agent (absent-by-expiry, not by identity); squash merges drop the trailers; a
query across the history (`git log --format=%(trailers)`) is documented, not wrapped.
