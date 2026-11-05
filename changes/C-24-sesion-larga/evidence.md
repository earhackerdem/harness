# Evidence — C-24-sesion-larga

Measured 2026-11-04, macOS, `/bin/bash` 3.2, Claude Code 2.1.317, branch `improve/C-24-sesion-larga`.

## Red, then green
| Step | Command | Result |
|---|---|---|
| baseline on the clean base | `make checks` | 14 checks · 1457 ok · 1 WRONG (C-19 AC4.4, environmental, see below); C-23 131/131 |
| red (commit `test(C-24)`) | `bash changes/C-24-sesion-larga/check.sh .` | 34 WRONG |
| green (commit `feat(C-24)`) | the same | 67 ok · 0 WRONG |
| red for the review's findings (`cf677a4`) | the same | 3 WRONG |
| green after the review | the same | **75 ok · 0 WRONG** (`validation/check.txt`) |
| whole repo, launcher `ORCH_*` unset | `make checks` | **15 checks · 1533 ok · 0 WRONG · 0 failed** (`validation/checks.txt`) |
| `make validation-check CHANGE=changes/C-24-sesion-larga` | | ready — 13 cases, 13 PASS |

## The real pass (`validation/real-pass.txt`)
Your real `compactions.jsonl` (read only) holds one row, with a non-null `session_id` — the brief's claim holds. That row replicated ×3 in a
scratch HOME with the same id gives the sweep notice plus `⏳ 3 compactions in this session …`; a different id gives only the sweep notice.
No real session with ≥ 3 rows exists on this machine, so the live trigger was not seen in a real startup.

## Criteria
| AC | Result |
|---|---|
| AC1 | ✅ session line from 3 (named constant), with or without a sweep; byte-identical to 0.5.2 for 2 rows, other session, no/odd `session_id`; exit 0 on garbage; `mark`/`swept` unchanged |
| AC2 | ✅ SKILL.md paragraph after step 7 |
| AC3 | ✅ section in `models-and-cost.md`, doc facts attributed to the orchestrator's reading (not re-fetched) |
| AC4 | ✅ 0.5.3, changelog, meta-improvement `applied`, journal, docs, CLAUDE.md row; C-23's check now asserts «0.5.2 or later» |
| AC5 | ✅ no private name in changed files or commit messages; `epe-4-review` untouched |

## Review (one round, calibrated by a 20-file, mostly-docs diff; the agent as gate by delegation of Saúl Pérez)
No finder subagent: `guard-review-brief` refused two briefs that carried the closed verdicts but not the whole `make closed` output
(15 KB), so I reviewed the diff myself against the same lenses (correctness, criteria, check strength, public repo). That is a weaker
review than independent finders and is said here. **3 found, 3 fixed, 0 rejected, 0 deferred** (red `cf677a4`, then green):
1. A log row whose `when` is not a string made `row.get("when","") > since` raise and silenced the whole notice, session line included
   → the comparison now requires a string (AC1.9).
2. AC2's greps ran over the whole SKILL.md and passed vacuously → asserted over the new paragraph only.
3. I had written «Cursor sends no `session_id`» in the docs without verifying it. What is verified: Cursor's wiring has no PreCompact
   hook, so nothing writes rows there (`.cursor/hooks.json` has none; `.github/hooks/guardrails.json` has both) → wording corrected
   in docs, changelog, story, validation.

## Archive
The folder stays in `changes/` as C-10…C-23 do (none is under `changes/_archive/`); the changelog fragment, journal and
meta-improvement are in this PR.

## Environment: a finding, not a fix
A headless child exports `ORCH_ADVISOR`/`ORCH_MODEL`; with them set C-19's `AC4.4` fails on a clean tree (same as noted in C-23). Run with
them unset: green. C-19's check could unset them itself; out of scope.

## Process notes (honest)
- `validation.md` was written after the code, not in its own earlier `test:` commit (`check.sh` red was).
- One `sed -i` was used on `check.sh` (a `$k»` quoting fix) before I used Edit; the content is in the diff.
- Not re-fetched: code.claude.com/docs/en/skills (the facts are the orchestrator's reading of 2026-11-04).
