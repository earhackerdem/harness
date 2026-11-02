# Plan — C-20-flujo-dev-staging-main

Status: APPROVED
Approved: 2026-11-02, by delegation of Saúl Pérez (author), via `/epe-autopilot`: «Corre `/epe-autopilot` de punta a punta y sin
pausas».

Second pass approved 2026-11-02, by delegation of Saúl Pérez (author), via the orchestrator's resume: «Ajusta el cambio a la
decisión y sigue sin pausas», after his decision «entonces toma el flujo de main, staging y dev, y toma lo mejor de GitFlow».
Design in `story.md` AC9-AC12: one flow, with `make tag`, a promotion that refuses while main has commits staging or dev lack, and
the names `feature/`, `fix/`, `hotfix/`. The `gitflow` model of the pass before it (f93f428) leaves in its own commit, history not
rewritten. One test per criterion: `check.sh` sections AC9-AC12, red first.

## Goal
A project sets `harness.json → branch_flow` and the harness opens change PRs against its development branch, promotes
dev → staging → main as PRs of the exact tested branch with a gate each, sends a hotfix from main back down, and every helper that
computes «the base branch» agrees. Without `branch_flow`, nothing changes.

## Scope / Out of scope
- In: `_config.py` (`flow`, `change_base`, stages added to `protected_branches`); `scripts/branch-flow.py` (`base`, `status`,
  `promote`, `hotfix`, `backmerge`) + `make flow|promote|hotfix|backmerge`; `check-prs.py`; `orchestrate.sh` (deny, worktree
  base); `tdd-check.py`, `worktrees.py`, `session-guard.py`, `check-journal.py`, `install-hooks.sh`; skills `epe-3-execute`,
  `epe-autopilot`, `epe-orchestrator` (+ `brief.md`), new `promote`; `docs/branch-flow.md`; `memory/research/branch-flows.md`;
  AGENTS.md, skills README, `docs/epe-cycle.md`; version 0.4.9.
- Out: deploying, tags, GitHub releases, server-side protection or Actions, two- or four-stage flows, a `harness.json` written by
  `make new`/`adopt` (opt-in per project).

## Design
`branch_flow: {"dev": <branch>, "staging": <branch>, "main": <branch>, "checks": [<command>…]}` (`checks` optional for the
config to be valid; `promote TO=staging` refuses while it is absent). Remote: `origin`.
- `_config.flow_problems(raw)` → list of messages; `_config.flow(cfg)` → the dict when valid, else None; `load()` appends the three
  stage branches to `protected_branches` when valid. `_config.change_base(cfg, branch)` → `main` for `hotfix/*`, else `dev`; None
  without flow. `_config.base_refs(cfg, branch, cwd)` → `["origin/<b>", "<b>"]` or None — the helpers try these first and keep
  their own list otherwise.
- `branch-flow.py base [--branch B] [--ref] [--flow-only]`: the PR base (name, or the best existing ref with `--ref`); without
  flow, origin/HEAD's branch or `main`, or nothing and exit 1 with `--flow-only`.
- `status`: config problems → exit 2; per pair, commits to promote; drift = non-merge commits of a later stage missing from an
  earlier one (`git rev-list --no-merges --count`) → exit 1 with the recipe that fixes it.
- `promote --to staging|main [--accepted-by N] [--version V] [--dry-run]`: fetch; refuse on drift between the pair; changes =
  first path component under `changes_dir` (and `_archive/`) of the files the range adds or modifies; staging: checkout at the
  source SHA and clean (tracked files), each change folder's `validation.md` through `validation-check.py` (none → listed, not
  blocking), each `checks` command (`shell=True`, cwd the checkout); main: `--accepted-by`, ≥ 1 `changelog.d/` fragment added
  in the range (not README/_legacy), notes = those fragments. Then: an open PR with that head and base → print it, exit 0; else
  `gh pr create --base <to> --head <from> --title … --body-file <tmp>`.
- `hotfix <slug>`: clean tree, `git switch --no-track -c hotfix/<slug> origin/<main>`.
- `backmerge [--dry-run]`: for staging and dev, if main has non-merge commits they lack: an open `main → <stage>` PR or a new one.
- `check-prs.py`: with flow, each PR is a promotion, a back-merge, a hotfix or a change; a change PR on staging/main ✗, a hotfix
  not on main ✗, a promotion whose `headRefOid` is not its `Tested SHA` ⚠, «behind» against its base, plus `status`'s drift lines.
  Without flow, today's code path.

## Interface contract
`make flow` · `make promote TO=staging|main [ACCEPTED_BY=…] [VERSION=…] [DRY_RUN=1]` · `make hotfix SLUG=…` ·
`make backmerge [DRY_RUN=1]`. Exit 0 ok · 1 refused (named reason) · 2 no or broken `branch_flow`. PR body lines read by
`check-prs`: `Tested SHA: <40 hex>`.

## Files to touch and citer inventory
| File | What changes | Who cites it |
|---|---|---|
| `.claude/hooks/_config.py` | flow helpers, protected stages, docstring key | guard-commands, every hook |
| `scripts/branch-flow.py` (new), `Makefile` (own `.PHONY` line) | recipes | AGENTS.md map, docs/branch-flow.md, promote skill |
| `scripts/check-prs.py` | stages | AGENTS.md git flow |
| `scripts/orchestrate.sh` | deny + worktree base | epe-orchestrator SKILL |
| `scripts/tdd-check.py`, `scripts/worktrees.py`, `.claude/hooks/session-guard.py`, `.claude/hooks/check-journal.py`, `scripts/install-hooks.sh` | base refs first | their docstrings |
| skills: `epe-3-execute`, `epe-autopilot`, `epe-orchestrator` (+ `brief.md`), `promote` (new, symlink) | base, promotion | skills README, AGENTS.md table |
| `docs/branch-flow.md`, `memory/research/branch-flows.md` (new) | doc, sources | AGENTS.md, docs/epe-cycle.md |
| `AGENTS.md`, `docs/epe-cycle.md`, `.agents/skills/README.md`, `VERSION`, `harness.json` | my lines only | — |

## Affected decisions
D3 (per-project config in `harness.json`) followed: one more key, read by `_config.py`. D4 (profiles) unchanged: the stages join
the protected list, so supervised blocks and autonomous warns. D6 (left out on purpose) not contradicted: no deploy. No decision
changes; the choice of model is recorded in the research note and the doc, not as a new D.

## Tickets
| ID | Type | Description | AC | Execution |
|---|---|---|---|---|
| T1 | tests | `changes/C-20-flujo-dev-staging-main/check.sh` (temp repos, bare origin, fake gh), red on 0.4.7 | all | single |
| T2 | development | `_config` + `branch-flow.py` + make | AC1-AC5 | single |
| T3 | development | check-prs, orchestrate, helpers | AC2, AC6, AC7 | single |
| T4 | docs | skills, doc, research, citers, version | AC7, AC8 | single |

`single`: `harness.json → code` is empty in the mother; the red is still committed first as `test:`.

## Test plan
| AC | Check (`check.sh`) |
|---|---|
| AC1 | no flow: `base` → `main`, promote/hotfix/backmerge exit 2; fixture: `base` → `20.0` / `main` on `hotfix/y`; three broken configs → `status` exit 2 naming the key, `guard-commands` still answers |
| AC2 | hook payloads, supervised: three pushes blocked, two pass; `orchestrate.sh deny` lists `20.0` and `stage` |
| AC3 | temp repo: pending validation → exit 1 naming C-2-b, no `gh pr create`; ready → body with Tested SHA, both changes, checks; failing check; wrong SHA; dirty; checks absent / `[]`; existing PR; dry run |
| AC4 | without ACCEPTED_BY; without fragment; both → base main head stage, notes, acceptance, SHA, VERSION, merge commit |
| AC5 | hotfix branch from origin/main, no upstream, base main; merged → status reports 1 missing from stage and 20.0; backmerge opens two; merged → clean; squash drift reported |
| AC6 | fake gh PR list: five PRs → each verdict; no flow → base main lines as today |
| AC7 | worktree base `20.0`; tdd-check since / worktrees zombie / check-journal base / install-hooks on a flow repo; skills grep |
| AC8 | doc and research sections, sources with dates, stdlib + 3.8 grammar, `/bin/bash`, AGENTS/README/cycle lines, 0.4.9, fragment, meta |

## Risks
- Long-lived environment branches drift; the drift check and «merge commit, never squash» are the mitigation, declared in the doc.
- A gate that runs the project's suites in the person's checkout can be slow; it is the project's own command, nothing else.

## Gate that closes the work
`bash changes/C-20-flujo-dev-staging-main/check.sh .` → 0 WRONG; C-10…C-18 checks pass; `scripts/doctor.sh`, `skills-check`,
`make validation-check CHANGE=changes/C-20-flujo-dev-staging-main`.
