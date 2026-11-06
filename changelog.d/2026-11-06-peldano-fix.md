- 2026-11-06 · 0.5.4 · **A rung for the small fix** (C-25, asked by Saúl Pérez after comparing ODD with the full cycle). Measured 2026-11-06, four runs
  per arm on one injected defect (same model, effort and report): the full `/epe-autopilot` and a light ODD-shaped flow both fixed it with the suite
  green and a test that fails on the old code; the light flow cost 0.205 USD against 0.36 and 1.4 min against 2.3, but only the full cycle (4 of 4,
  against 0 of 4) said that rows already stored keep the old amounts. `/triage` gets the rung **fix** between «nothing» and «change»: reproduce
  red first («0 of 0 tests» is not a result), smallest fix, boundary and neighbor, the line `Stale data: none | …`, one `[FIX]` commit, no
  folder. It runs under the autonomous profile; under supervised `gate-plan` still blocks, so there it stays on change (open). Evidence:
  `memory/research/odd-vs-epe-fix.md`. Check: `changes/C-25-peldano-fix/check.sh`.
