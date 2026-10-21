### Control arms, 5 runs each: bare Claude Code, and OpenSpec without the harness <a id="lab-blog-controls"></a>
Same runner, same prompt instructions (the prompt itself told every arm to stop before approval, write tests first,
commit `test:` before `feat:`, leave evidence and validation), 2026-10-09 10:40–14:00; the first attempt died with the
Claude Code session at batch 4 and batches 4–5 were rerun. All 20 runs of the four arms ended with `end_turn`.
Raw: `lab/runner/metrics-2026-10-09-4arms.json` · **[VERIFIED]**.

| Median (min–max) | harness | harness + OpenSpec | bare | OpenSpec only |
|---|---|---|---|---|
| Fully compliant runs | 5/5 | 5/5 | **5/5** | **5/5** |
| Cost per run (both phases) | $8.5 | $8.4 | **$2.6** | **$2.2** |
| Minutes (both phases) | 19 | 21 | 10 | 11 |
| Turns (both phases) | 104 | 100 | 54 | 38 |
| Contract (AC or scenarios) | 9 | 28 | 15 | **36** |
| Tests | 16 | 28 | 18 | **97** (71–110) |
| `test:` commits | 4 | 3 | **10** | 6 |
| Code lines · test lines | 349 · 680 | 408 · 632 | 370 · 451 | 438 · 902 |

- **The uncomfortable reading.** For the first change of an empty repo, with perfect instructions in the prompt,
  the model complies on its own: 10/10 control runs stopped before approval, committed red before green, left
  evidence and validation, with no gate, no barrier, no skill. The harness added no compliance here because there
  was nothing to force. And it cost **about 3× the tokens and 2× the time** for the same result: reading memory,
  skills, the product layer, and the tester/implementer subagents.
- **What the layers did change.** OpenSpec's artefacts raise the size of the behaviour contract in both arms where
  they appear (28 and 36 scenarios vs 9 and 15), and OpenSpec alone produced the most tests by far (97, real test
  methods, including unit tests of internal layers), at the lowest cost. The harness arm produced the smallest
  contract (9 AC) and the fewest tests.
- **Granularity.** `bare` made the most red→green cycles (10), because the prompt said "for each ticket" and
  nothing constrained ticket size; the harness's `Execution` field gave 4–6 every time; OpenSpec arms 3–6.
- **What this experiment cannot see, and where the harness must earn its cost:** a second change on existing code
  (MODIFIED requirements, regressions), a session that starts cold and depends on `memory/`, an operator who does
  not write the ideal prompt, several people, the content flavor. Here the operator was the prompt; in real use the
  harness is what replaces that operator. The honest conclusion is: **the harness's value is not visible in a
  one-shot greenfield task with ideal instructions; it has to be measured where instructions are imperfect and
  state must survive sessions**, and its fixed cost (≈ $6 per change today) has to come down.
