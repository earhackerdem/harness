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

## Second pass: what Saúl Pérez meant (2026-11-02)
Accepted by delegation of Saúl Pérez (author), via the orchestrator's resume. He pointed at
https://www.atlassian.com/git/tutorials/comparing-workflows/gitflow-workflow (read with curl, 2026-11-02; WebFetch only returned
the site's navigation). Gitflow against what was built:

| Gitflow (the page) | Built so far | Decision |
|---|---|---|
| permanent `develop` + `main` | permanent dev + staging + main | both: `model: "gitflow"` and `"environments"` (default). Odoo.sh's `stage` is permanent, so Gitflow alone cannot serve it |
| `feature/*` from develop, back to develop | change PR to dev, `feat/` | ✅ works; `feature/` named in AGENTS.md and `epe-3-execute` |
| `release/*` from develop: «only bug fixes, documentation generation, and other release-oriented tasks» | ❌ none | new: `promote TO=staging VERSION=…` cuts it behind the same gate; `check-prs` flags a feature on it |
| release merged into main «and tagged with a version number» | PR staging → main, no tag | new: `make tag`, both models |
| «it should be merged back into develop» | back-merge from main's SHA | ✅ the same commits; targets adapted |
| hotfix from main, into «both main and develop (or the current release branch)», tag | hotfix + back-merge, no tag | ✅ + `make tag`; the open release is a back-merge target |
| `git flow` extension (`init`, `release start/finish`) | — | not used: `finish` merges locally and pushes, against «merge is always human» |
| `support/*` (a prefix in `git flow init`, no procedure) | — | left out, said in the doc |

[VERIFIED] the page opens with «Gitflow is a legacy Git workflow … Gitflow also can be challenging to use with CI/CD. This post
details Gitflow for historical purposes», and closes with «The workflow is great for a release-based software workflow». So:
[OPINION] the doc presents three rungs — no flow for continuous delivery, `gitflow` for scheduled releases, `environments` when a
platform or contract imposes a permanent staging branch — and does not recommend Gitflow as a default.

Empirical: `git describe --tags --abbrev=0 --match 'v[0-9]*' <ref>` finds the last tag, and the default `protected_branches`
already holds `release`, whose rule blocks `release/…` (`guard-commands.py:37`), so a fix reaches a release branch only by PR.
Code to touch: `_config.py` (`flow_problems`, `flow`, `load`, `merged_into`), `branch-flow.py` (status, promote, backmerge, new tag),
`check-prs.py` (`flow_checks`), `orchestrate.sh` (deny), Makefile, the `promote` skill, the doc, AGENTS.md, `epe-3-execute`.

Also resolved: the «plugin» is most likely the `git-flow` extension the page uses throughout, not a Marketplace app. [OPINION]
until Saúl confirms.

**Superseded the same day.** Saúl Pérez chose: «entonces toma el flujo de main, staging y dev, y toma lo mejor de GitFlow». The
`gitflow` model in the table above was built (f93f428) and retired. What stays from it: `make tag`, the hotfix with a mandatory
back-merge, and the names. The first row now reads «the one flow, dev + staging + main», and the `release/*`, `support/*` and
`git-flow` rows are left out, with their reasons in `docs/branch-flow.md § What it takes from Gitflow`.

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
