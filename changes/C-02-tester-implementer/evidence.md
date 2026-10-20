# Evidence — C-02-tester-implementer

Date: 2026-10-08 · Branch: `main` (repo has no commits yet; no PR) · Executed by: Claude for Saúl Pérez (author)

## Automated tests
| Command | Result (numbers) | Errors in log | Skipped | Truly-green verdict |
|---|---|---|---|---|
| `guard-tests.py` × 8 payload files (roles × paths × profiles, env fallback, `tests=[]`) | 8/8 as expected: implementer→tests blocked (supervised) / warned (autonomous); tester→code blocked; implementer→code, tester→tests, no role, memory path, `tests=[]` silent; `HARNESS_ROLE` fallback blocks | 0 | 0 | ✅ |
| `scripts/tdd-check.py` × 8 cases on a fake repo (scratchpad `tdd/repo`) | A red only → 0 · B green after red → 0 · C tests edited after red → 1 with the diff · D branch without `test:` → 1 · E default `--since` → 0 · F glob `tests/*.py` → 0 · G `tests=[]` → 1 · H not a repo → 2 | 0 | 0 | ✅ |
| `py_compile` hooks + `lint.py` over `guard-tests.py` | ok, exit 0 | 0 | 0 | ✅ |
| `make doctor` ×3 repos | everything checks out; 12 hooks registered; `tests=[]` shown as "barrier off" | 0 | 0 | ✅ |
| `make skills-check` ×3 repos | 14 skills · 0 errors (new `make tdd-check` citation resolves) | 0 | 0 | ✅ |
| `make new FLAVOR=development` → scratchpad | `tests=["tests/","test/","spec/","__tests__/"]`, doctor "barrier on", agents tester/implementer present; `make tdd-check` → "no commits yet" exit 1 | 0 | 0 | ✅ |
| `make adopt` → fake repo | `tests: []` written | 0 | 0 | ✅ |
| `gate-plan.py` regression (code path, no plan) | still blocks | 0 | 0 | ✅ |
| `dod-checker` agent over the plan's 13-box checklist | 13 pass, 0 fail, 0 n/a, 0 unverifiable, each with a literal quote | 0 | 0 | ✅ |

## Red before green (tasks executed as test→impl)
| Task | Red run: command → failures | `test:` commit | Green run | `make tdd-check` |
|---|---|---|---|---|
| T-01, T-02 | not applicable as `test→impl`: this repo has no test runner and no commits, so the payload matrix and the fake repo were run by the orchestrator in both roles. **Declared**: the first project that fills `tests` is the real exercise of the barrier. | — | — | — |

## Traceability AC → test
| AC | Test(s) | File:line | Status |
|---|---|---|---|
| AC1 | plan/tasks templates + epe-2-plan rule; dod boxes 1, 2, 4 | `templates/development/plan.md:17-36`, `epe-2-plan/SKILL.md:26-32` | ✅ |
| AC2 | guard-tests payload matrix (8); dod boxes 6-8 | `.claude/hooks/guard-tests.py`, `_config.py is_test`, `_harness.py role` | ✅ |
| AC3 | tdd-check cases A–H; evidence template row; dod boxes 3, 9 | `scripts/tdd-check.py`, `templates/development/evidence.md:9-11` | ✅ |
| AC4 | agents + roles section; skills-check; dod boxes 5, 10 | `.claude/agents/tester.md`, `implementer.md`, `epe-3-execute/SKILL.md § Roles` | ✅ |
| AC5 | doctor + skills-check ×3; `tests=[]` silent; content templates untouched | runs above | ✅ |

## Cross regression
`gate-plan` still blocks code without a plan and ignores exempt paths; `lint.py` accepts the new hook; the content
projects received the same hooks, settings, templates, skills, agents, scripts and docs and stay green.
`guard-git-add` blocked twice during this change: once a broad add (`-A`) aimed at the **scratchpad fake repo** (it
reads this repo's startup snapshot, not the command's directory) and once a heredoc that merely **mentioned** the
pattern. Both false positives, in the inbox.

## Declared debt
- The barrier is verified with payloads and a fake repo, not inside a live subagent: the first development project
  with `tests` filled is the real test (inbox already has "test the hooks inside Cursor and VS Code").
- Cursor has no pre-edit event: there the barrier is `make tdd-check` only (docs/ides.md).
- `tdd-check` cannot prove the red run failed; the orchestrator records the numbers.
- `guard-git-add` false positives (see cross regression).
