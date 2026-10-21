### After C-08/C-09: the lean harness and the OpenSpec engine, 5 runs each <a id="lab-blog-lean"></a>
Same runner and prompt, 2026-10-10 17:03–18:25, launched detached (`nohup … & disown`), all 10 runs `end_turn`.
Raw: `lab/runner/metrics-2026-10-10-6arms.json` · **[VERIFIED]**.

| Median (min–max) | harness (before) | **harness-lean (C-09)** | harness+OpenSpec (lab setup) | **openspec-engine (C-08 + C-09)** | bare | OpenSpec only |
|---|---|---|---|---|---|---|
| Fully compliant runs | 5/5 | 4/5 (see note) | 5/5 | **5/5** | 5/5 | 5/5 |
| Cost per run | $8.5 | **$4.4** | $8.4 | **$4.5** | $2.6 | $2.2 |
| Minutes | 19 | 11 | 21 | 8 | 10 | 11 |
| Turns | 104 | 62 | 100 | 62 | 54 | 38 |
| Contract (AC or scenarios) | 9 | 11 | 28 | **29** | 15 | 36 |
| Tests | 16 | 56 (17–89) | 28 | 31 | 18 | 97 |
| `test:` commits | 4 | 4 | 3 | 5 | 10 | 6 |
| `openspec validate --all --strict` | — | — | 2/5 | **5/5** | — | 1/5 |

- **Cost halved, guarantees kept.** C-09 took the harness from 3.3× bare to **1.7× bare** ($4.4 vs $2.6), with the same
  gate, `test:`-first commits, `tdd-check`, evidence and validation. The remaining premium buys memory, the product
  layer, triage and the roles above the size threshold.
- **Note on 4/5:** `harness-lean-4` committed a `single` scaffold ticket as `feat(C-01): scaffold src/blog and tests`
  before its first `test:` commit; the collector's "every feat after a test" rule flags it. By intent it is compliant
  (no behaviour in the scaffold); the label should be `chore:`. The metric is kept strict.
- **The engine arm is the best combination measured:** OpenSpec's contract (29 scenarios) and tests (31), the harness's
  process (5/5), the lowest wall time (8 min) and `validate --strict` passing in every run, because the injected
  config rule asks for short requirement texts (the lab-setup arm passed 2/5). Cost $4.5.
- **Lean tests jumped to 56 median (17–89):** with `roles: auto` the orchestrator wrote many tests itself; variance is
  high. Not a target, just observed.
- **Still not measured:** second increment on existing code, cold session on `memory/` only, content flavor.
