# Plan — C-02-tester-implementer

Status: APPROVED
Date: 2026-10-08 · Approved by: Saúl Pérez (author) on 2026-10-08 ("procede", clarified the same day as: the barrier, deterministic enforcement, parallel only with a written contract)

## Goal
A development task can be executed as tester → implementer with a barrier the hooks enforce and git verifies; the
plan decides it per task; content and small work are untouched.

## Scope / Out of scope
- In: plan/tasks/evidence templates, `epe-2-plan` and `epe-3-execute` rules, two agents, `harness.json` → `tests`,
  `guard-tests.py` registered in Claude and VS Code settings, `scripts/tdd-check.py` + `make tdd-check`, docs
  (epe-cycle, flavors, ides, AGENTS, CLAUDE, README one line), D11, inbox rows, sync to the two content projects.
- Out: core + flavor packs restructure (inbox); hooks in Cursor subagents; Workflow-based orchestration.
- Assumption: `tests` defaults to `[]` so the hook is silent in every project until it is filled; `make new
  FLAVOR=development` seeds `["tests/", "test/", "spec/", "__tests__/"]`.

## Design
- **Barrier** = role × path class. Roles come from the payload (`agent_type`) or `HARNESS_ROLE`. Path classes:
  test (`tests` prefixes/globs) vs code (`code` minus tests). implementer ∧ test → block/warn; tester ∧ code-not-test
  → block/warn; anything else silent. Discarded: `.epe/role` marker (see exploration §3).
- **Red before green** = sequence enforced by git: tester commits `test(<slug>): …` after a failing run; `tdd-check`
  finds the newest `test:` commit since the base and diffs the test paths to HEAD. Discarded: re-running the red
  automatically (would need a checkout; the orchestrator re-runs it by hand and records numbers).
- **Parallel** only if `plan.md § Interface contract` is non-empty for the shared files and tasks touch disjoint
  files; each role in its own worktree (AGENTS.md concurrency rule).

## Files to touch and citer inventory
| File | What changes | Anchor | Who cites it |
|---|---|---|---|
| `.claude/hooks/_config.py` | `tests` default + `is_test()`; docstring | `DEFAULTS` | gate-plan, lint, check-journal |
| `.claude/hooks/_harness.py` | `read()` returns `agent` | `"tool_name" in data` | all PreToolUse hooks |
| `.claude/hooks/guard-tests.py` | new | — | settings.json, guardrails.json, CLAUDE.md table, docs/ides.md |
| `.claude/settings.json`, `.github/hooks/guardrails.json` | register the hook | `gate-plan.py` lines | doctor counts them |
| `.claude/agents/tester.md`, `implementer.md` | new | — | AGENTS.md repo map, epe-3-execute |
| `scripts/tdd-check.py`, `Makefile` | new target `tdd-check` | `## --- EPE cycle ---` | epe-3-execute, skills-check (make targets) |
| `templates/development/plan.md`, `tasks.md`, `evidence.md` | Interface contract, Execution column, red-run row | `## Tickets`, `## Phase 1`, `## Automated tests` | epe-2-plan, epe-3-execute |
| `.agents/skills/epe-2-plan/SKILL.md`, `epe-3-execute/SKILL.md` | execution rule; roles section | `## Plan contents`, `## Per-task cycle` | AGENTS.md skills table |
| `harness.json`, `scripts/new-project.sh`, `scripts/adopt.sh` | `tests` key | `"code"` | doctor |
| `docs/epe-cycle.md`, `docs/flavors.md`, `docs/ides.md`, `AGENTS.md`, `CLAUDE.md`, `README.md` | one section / row / line each | see anchors in tasks | — |
| `memory/decisions.md` (D11), `memory/inbox.md` | record | `## D10` | — |

## Affected decisions
None contradicted. New D11. D4 (profiles) reused: block vs warn.

## Interface contract
`guard-tests.py` stdin: the PreToolUse payload; stdout: the `respond()` JSON; exit 0. `tdd-check.py [--since REF]
[--tests P ...]` exit 0 clean / 1 failure / 2 no git. `make tdd-check [SINCE=ref]`.

## Tickets
| ID | Type | Description | AC | Execution |
|---|---|---|---|---|
| T-01 | development | `_config.tests`, `_harness.agent`, `guard-tests.py`, registrations | AC2 | test→impl (the payload files are the tests; this repo has no test runner, so the orchestrator plays both roles with the barrier noted as debt) |
| T-02 | development | `tdd-check.py` + target | AC3 | test→impl (same note) |
| T-03 | configuration | templates, skills, agents | AC1, AC4 | single |
| T-04 | docs | docs, AGENTS, CLAUDE, README, D11, inbox | all | single |
| T-05 | configuration | `tests` seeds in generator/adopt, sync to the content projects, doctor/skills-check | AC5 | single |

## Test plan (one row per AC, mandatory)
| AC | Unit | Integration / HTTP | End-to-end | Manual validation |
|---|---|---|---|---|
| AC1 | dod-checker over the plan template | — | — | read the template |
| AC2 | 5 payload files through `make hook-test HOOK=guard-tests`: implementer→tests blocked (supervised) / warned (autonomous); tester→code blocked; implementer→code passes; no role passes | — | — | — |
| AC3 | fake repo in the scratchpad: red commit + clean → exit 0; tests modified after → exit 1; no `test:` commit → exit 1 | — | — | — |
| AC4 | `skills-check` (targets cited exist); agents compile as frontmatter | — | — | read the brief section |
| AC5 | `make doctor` + `make skills-check` in the three repos; `guard-tests` with `tests=[]` silent | — | — | — |

## Non-functional constraints the plan addresses
| # | How |
|---|---|
| exit 0 on error, py ≥ 3.8 | same pattern as gate-plan |
| Cursor without pre-edit | declared in docs/ides.md; tdd-check covers |

## Risks and regressions
- A hook registered but failing would block every edit: `py_compile` + hook-test before registering.
- `tdd-check` on this repo (0 commits) cannot be exercised here: fake repo.

## Gate that closes the work
`make doctor` and `make skills-check` green in the three repos; hook-test matrix; tdd-check on the fake repo.

## Delivery phases
1. Config + hook + registrations. 2. tdd-check. 3. Templates, skills, agents. 4. Docs and memory. 5. Seeds and sync.
