# ODD against the EPE cycle on a small fix (measured 2026-11-06, four runs per arm)

Asked by Saúl Pérez (author): is ODD a good lighter alternative for fixes, where the full cycle is ceremony?

## What ODD is [VERIFIED 2026-11-06, the project's own docs]
**Organic Driven Development**, the default flow of gentle-ai v3 (Gentleman Programming). It is that project's term, not an industry
standard: a general web search found no other methodology under that name. Seven steps: authorize · explore · resolve uncertainty · classify
(small = resumable from the request plus `git diff`; the number of files does not decide) · track (one `odd/tasks/<x>.md`, only if large) ·
implement test first · close with verified proof. An independent reviewer only for a named high-risk item.
Sources: github.com/Gentleman-Programming/gentle-ai (docs/usage.md) · github.com/Gentleman-Programming/gentle-shell. Their performance
numbers are the project's own (n=1), not independently evaluated.

## Design
A 40-line addon (10 % group discount from 50 guests, 30 % deposit, stored computed fields), 4 green tests, in a local repo with no remote, in two
sibling instances of the same Odoo 20.0 environment at the same base commit. One injected defect (`>=` → `>` on the group minimum), the
existing tests stay green. The same literal client report, the same model (Sonnet 5.5), the same effort (medium) and the same delivery
rules. Arm A: `/epe-autopilot`, supervised hooks. Arm B: an ODD brief (no `epe-*` skills, no change folder), autonomous hooks. Each run
restarts from the defective commit; each branch was checked by mutation (the fix's tests against the old code must fail).

## Results (tokens once per `message.id`; cost and minutes from the `claude -p` RESULT line)
| | A · EPE autopilot (4 runs) | B · ODD brief (4 runs) |
|---|---|---|
| Fix correct, suite green, test fails on the old code | 4 of 4 | 4 of 4 |
| Cost, mean (range) | 0.36 USD (0.32–0.40) | 0.205 USD (0.18–0.22) |
| Minutes, mean (range) | 2.3 (1.5–2.8) | 1.4 (1.2–1.5) |
| Tool calls, range | 14–17 | 9–12 |
| Commits · files · lines per branch | 2–3 · 5–9 · +52 to +138 | 1 · 2 · +5 |
| Said that rows already stored keep the old amounts | **4 of 4** | **0 of 4** |

[OPINION, n=4 per arm, one tiny module]: the lighter flow costs about 40 % less and fixes just as well; what it dropped was the one
question that matters after a fix in a model with stored computed fields. The recipe in `/triage` (rung fix) keeps that question.

## Friction found [VERIFIED in the runs]
1. `guard-aislamiento` blocks in both profiles when `.epe/active` points at another client: a flow with no change folder cannot clear it.
   (One run, 2.8 min and 0.27 USD, ended with no fix for that reason; the stale file was moved aside and the run repeated.)
2. Under `supervised`, `gate-plan` blocks a fix with no approved plan by design: the lighter flow fits only `autonomous` today.
3. The full cycle wrote its artifacts through Bash heredocs, which `gate-plan` and `lint` do not see (documented limit).
4. `just cambio` needs a remote `origin`; with a local repo the agent improvised `git checkout -b`.
5. A suite that loaded no module reported «0 failed, 0 error(s) of 0 tests» and the real-green verdict said green. `verde-real` has no
   minimum of tests run (open).
6. A suite started right after an edit can die when the file watcher restarts Odoo; a retry passes.

## Limits
One module of 40 lines, one defect, one model and effort, runs of one arm in parallel with the other (shared Docker CPU), an ODD brief that is
my reading of the docs rather than the tool installed. Cost is the RESULT line, not a bill.
