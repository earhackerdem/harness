# Exploration — C-20-flujo-dev-staging-main

Matrix accepted by delegation of Saúl Pérez (author), via `/epe-autopilot` («Corre `/epe-autopilot` de punta a punta y sin
pausas»), 2026-11-02.

## Per criterion
| AC | State | Anchor (measured 2026-11-02) |
|---|---|---|
| AC1 | ❌ new | `grep -rn "branch_flow\|promot" .agents .claude scripts docs AGENTS.md Makefile`: nothing; `_config.py:46-60` has no such key |
| AC2 | 🟡 partial | `guard-commands.py:32-37` blocks a push to each `protected_branches` (escaped, so `20.0` works; `HEAD:stage` matches `(?:\s|:)`); `orchestrate.sh:42` reads the same list. Neither knows a stage branch outside it |
| AC3 | 🟡 partial | the validation gate exists (`scripts/validation-check.py`, C-18) per change folder; nothing collects the folders a range of commits brings, runs the suites at a SHA or opens a promotion PR |
| AC4 | 🟡 partial | `changelog.d/` fragments per change (`docs/memory.md`), `make changelog` renders «on main or in a release PR» (`Makefile`); no release notes, no acceptance record |
| AC5 | ❌ new | no hotfix recipe; `orchestrate.sh:191` already cuts branches `--no-track` (the same need) |
| AC6 | 🟡 partial | `scripts/check-prs.py:24` hard-codes `PRINCIPAL = "main"`: stacked, behind and dead-base checks against `main` only |
| AC7 | 🟡 partial | «the base branch» is computed in six places, all `main`-first: `check-journal.py:66-68`, `tdd-check.py:28-29`, `session-guard.py:45`, `worktrees.py:57-61`, `install-hooks.sh:7`, `orchestrate.sh:182`; skills: `epe-3-execute/SKILL.md:15,119`, `epe-autopilot/SKILL.md:30-33`, `epe-orchestrator/SKILL.md:41` and `brief.md:12` |
| AC8 | ❌ new | `docs/` has no branching doc; `memory/research/` no branching note |

## Empirical
- `gh 2.102.0`: `gh pr create --base <b> --head <h> --title --body-file` exists; `gh pr list --json` offers `baseRefName`,
  `headRefName`, `headRefOid`, `body`, `isCrossRepository` (`gh pr list --json` with no field lists them). So a promotion PR is a PR
  whose head is a stage branch, and «head moved past the tested SHA» is `headRefOid` against the SHA in its body.
- `harness.json` is project-owned: `scripts/harness-sync.py:122-132` only rewrites `harness_version`. A project gets the code
  with `make harness-update` and adds `branch_flow` itself; nothing to migrate.
- A worktree's hooks read `harness.json` from the main checkout (`_config.py:62-73` `root()`), so this branch's hooks do not see
  a `branch_flow` set here; the checks run the hooks with fixtures.
- `/bin/bash` 3.2.57 and python 3.9.6 on this machine (3.8 grammar checked with `ast`, as C-18 did).

## Research
Delegated to a research subagent with primary sources; recorded in `memory/research/branch-flows.md` (AC8).

## Citer inventory
What asserts «PR to the default branch» or computes `main` as the base: the six helpers and four skill spots above, AGENTS.md
«Git flow» (line 98), `docs/epe-cycle.md` guardrails, `_config.py` docstring (keys), the skills README table, `harness.json`
(`harness_version`), `VERSION`. Each one is touched in this change or is left true without `branch_flow` (the default path stays
the current code path).

## Constraints
- Shared files with C-19 and C-21 (AGENTS.md, README, Makefile, `docs/epe-cycle.md`, VERSION, harness.json): only my lines; the
  Makefile recipes go under their own `.PHONY` line, as C-17 did, so the shared `.PHONY` line is not rewritten.
- No network in the check: a local bare `origin` and a fake `gh`.
- Without `branch_flow`, every helper takes today's path (AC1, AC6 «today's output»).
