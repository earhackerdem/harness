### Replication, 5 runs per arm (same day, 21:00–22:44) <a id="lab-blog-5x"></a>
Runner `~/projects/personal/lab/runner/` (prompt fixed: python3 on PATH, 3.9+; initial commit before phase 1), metrics
pre-registered in `collect.py`, suites re-run by the collector, not read from the reports. Raw table in
`runner/metrics-2026-10-08.json`. All 10 runs ended with `end_turn` (no usage cut) · **[VERIFIED]**.

| Metric, median (min–max) | harness (n=5) | harness + OpenSpec (n=5) |
|---|---|---|
| Fully compliant runs (no code before approval, every `feat` after a `test`, `tdd-check` ✓, suite green, evidence + validation) | **5/5** | **5/5** |
| Phase 1 cost · min · turns | $1.88 (1.70–1.94) · 6.3 · 40 | $2.05 (1.87–2.19) · 6.6 · 42 |
| Phase 2 cost · min · turns | $6.58 (6.20–7.94) · 12.4 (4.4–19.5) · 64 (31–83) | $6.37 (5.56–7.36) · 14.8 (2.3–16.1) · 58 (17–68) |
| Behaviour contract | 9 AC (9–12) | 28 scenarios (24–31) |
| Tests · suite seconds | 16 (15–27) · 1.8 | 28 (25–32) · 1.9 |
| `test:` commits (red→green cycles) | 4 (4–6) | 3 (1–5); two runs did a single red→green for everything |
| Code lines · test lines | 349 · 680 | 408 · 632 |
| `openspec validate --all --strict` | — | 2/5 pass; the 3 failures are warnings "requirement text > 500 characters" (style), structurally valid |

- **Reading.** The pilot's differences were not noise in one respect and were noise in another. **Not noise:** the
  OpenSpec arm writes a contract about three times larger (28 scenarios vs 9 AC) and nearly twice the tests (28 vs
  16), in every run, at the same cost. **Noise:** execution time and turns swing 4× within each arm (4.4–19.5 min)
  and overlap completely; cost is identical within ±$1. **Process compliance is 10/10:** the gate, the red-before-green
  by git and the delivery artifacts held in every run of both arms, headless, without a human watching.
- **One structural difference in our favour:** the harness plan's `Execution` per ticket produced 4–6 red→green
  cycles in every run; OpenSpec's `tasks.md` carries no such field, and two of five runs collapsed everything into one
  red commit and one feat commit (compliant by the letter, coarse in practice). If we lean on OpenSpec, that rule has
  to be injected into its tasks template, or the granularity is left to chance.
- **What this does not say:** nothing about review, archive, the next increments, nor about a human operator. It
  says the harness's deterministic parts hold under repetition, and that the change-layer choice decides the size of
  the behaviour contract, not the compliance.
