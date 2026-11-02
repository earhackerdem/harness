## C-20: a dev → staging → main flow, configured per project, with a PR and a gate at each promotion

**Origin:** Saúl Pérez (author), 2026-11-02: «Hacer seguir el flujo sugerido por Atlassian de Dev -> Staging -> Main. Lo estoy
simplificando mucho, pero incluso tienen un plugin para seguir este flujo... Como ya tenemos un harness que tiene las 3 ramas,
podemos hacer que siga este flujo. … Quiero que funcione para cualquier stack y no solo para Odoo … Investiga lo que necesites.
Creo que se resuelve con infra del harness más skills.» The project that motivated it, odoo-harness, already has three branches per
client repo: `<version>` (development, e.g. `20.0`), `stage` and `main`, as Odoo.sh does. Today in the mother a task is one branch
with a PR to the default branch, a human merge and `protected_branches`; there are no stages.
**Triage:** change, several chained artifacts — a `harness.json` key, a script with four recipes, two hooks and five scripts that
compute «the base branch», three skills that open PRs, one new skill, a doc and a research note (2026-11-02). Harness first: done in
the mother, brought to projects with `make harness-update`, configured in each `harness.json`.

### Story
As the person who ships a project of any stack through three long-lived branches (development, staging, production), I want change
PRs to land on the development branch and each promotion to be its own PR with its own gate (suites and the agent-run validation
before staging; the human's acceptance in staging, a changelog and release notes before production), and a hotfix to go from
production back down to staging and development, so that what reaches production is exactly what was tested and accepted, and no
fix is lost on the way back.

### Acceptance criteria
Fixture used below: `harness.json → "branch_flow": {"dev": "20.0", "staging": "stage", "main": "main", "checks": ["make test"]}`, a
temporary repo with a local bare `origin` (no network) and a fake `gh` on the `PATH` that records its arguments.

**AC1 — Configuration, off by default.** Given a `harness.json` without `branch_flow`, When `python3 scripts/branch-flow.py base`
runs on `feat/x`, Then it prints the default branch (`main`, or `origin/HEAD`'s), and `promote`, `hotfix` and `backmerge` exit 2
saying there is no `branch_flow`. Given the fixture, Then `base` prints `20.0` on `feat/x` and `main` on `hotfix/y`. Given a
`branch_flow` with `staging` missing, two stages with the same branch, or a non-string value, When `make flow` runs, Then it exits 2
naming the key, and the hooks keep working with `protected_branches` (no traceback).

**AC2 — The three branches take no direct push.** Given the fixture with `protected_branches: ["main"]` and the supervised profile,
When `guard-commands` sees `git push origin 20.0`, `git push origin HEAD:stage` and `git push origin main`, Then each is blocked;
`git push -u origin feat/x` and `git push -u origin hotfix/y` pass; and `orchestrate.sh deny` lists a push to `20.0` and to `stage`.

**AC3 — Promotion to staging: suites and the agent-run validation.** Given `origin/20.0` two changes ahead of `origin/stage`
(`changes/C-1-a/validation.md` ready, `changes/C-2-b/validation.md` with a `pending` case), When `make promote TO=staging` runs in a
clean checkout at `origin/20.0`'s SHA, Then it exits 1 naming `C-2-b` and opens nothing; once C-2-b is ready, it runs each
`checks` command, and opens `gh pr create --base stage --head 20.0` whose body carries `Tested SHA: <sha of origin/20.0>`, both
changes and each check with its exit code. A failing check → exit 1, no PR. A checkout not at that SHA, or dirty → exit 1 with the
command that fixes it. `checks` absent → exit 1 asking for it; `checks: []` → passes and the body says no suite is configured. An
open `20.0 → stage` PR → says so and opens no second one. `DRY_RUN=1` prints the body and opens nothing.

**AC4 — Promotion to production: human acceptance, changelog, release notes.** Given `origin/stage` ahead of `origin/main`, When
`make promote TO=main` runs without `ACCEPTED_BY`, Then it exits 1 saying that only a person accepts in staging; with
`ACCEPTED_BY="Ana Gómez"` but no new `changelog.d/` fragment in `main..stage`, it exits 1; with both, it opens
`gh pr create --base main --head stage` whose body holds the release notes (each new fragment), `Accepted in staging by Ana Gómez`,
`Tested SHA: <sha of origin/stage>`, `VERSION` when given, and «merge commit, never squash or rebase».

**AC5 — Hotfix from production, back to staging and development.** Given the fixture, When `make hotfix SLUG=fix-iva` runs, Then
`hotfix/fix-iva` exists cut from `origin/main` with no upstream and `base` prints `main`. Given that hotfix merged into
`origin/main` (simulated), When `make flow` runs, Then it reports 1 commit of `main` missing from `stage` and from `20.0`; `make
backmerge` opens `main → stage` and `main → 20.0`; once both are merged, `make flow` reports nothing missing and `backmerge` says
there is nothing to do. And a promotion merged by squash (a commit on `stage` not in `20.0`) is reported as drift.

**AC6 — `make check-prs` understands the stages.** Given the fixture and open PRs `feat/a → 20.0`, `feat/b → main`,
`hotfix/c → 20.0`, `20.0 → stage` (body `Tested SHA` = its head) and `stage → main` (body `Tested SHA` older than its head), When
`check-prs` runs, Then `feat/b` is flagged ✗ with `gh pr edit <n> --base 20.0`, `hotfix/c` ✗ with `--base main`, the two promotions
are named as promotions, the second ⚠ «its head moved past the tested SHA», and «behind» is measured against each PR's base. Given no
`branch_flow`, Then its output is today's (base `main`).

**AC7 — Skills and helpers open against the development branch.** Given `branch_flow`, When an agent follows `epe-3-execute`,
`epe-autopilot` or `epe-orchestrator` (and its brief template), Then each branches from and opens the PR against
`python3 scripts/branch-flow.py base`; `orchestrate.sh worktree` cuts the branch from `20.0`; `tdd-check`'s default `--since`,
`worktrees` / `session-guard` (what counts as merged), `check-journal`'s diff base and `install-hooks` use `20.0`; and a new skill,
`promote`, says when to run each recipe, which gate each promotion has, that the acceptance in staging is never delegated (also in
`epe-autopilot`'s «never» column) and that promotions merge with a merge commit.

**AC8 — Written for any stack, portable, versioned.** Given `docs/branch-flow.md`, When someone with a project of any stack reads
it, Then they find the configuration, the three kinds of PR and their gates, the merge strategy, the hotfix, and how an existing
project adopts it (its three branches, the remote's default branch, server-side protection); `memory/research/branch-flows.md`
records Atlassian's guidance and the plugin, GitHub flow, trunk-based, Gitflow, GitLab flow and Odoo.sh with dated primary
sources, [VERIFIED] apart from [OPINION], and the recommendation with its argument. The script runs on python 3.8+ stdlib, the
check on `/bin/bash` 3.2 without network; AGENTS.md (git flow, map, skill table), the skills README, `docs/epe-cycle.md`, version
0.4.9, a changelog fragment and the meta-improvement are in place.

### Notes
**Assumptions by delegation** (Saúl Pérez, author, via `/epe-autopilot` from a headless orchestrator):
- **Promote the exact tested branch, not a copy.** The promotion PR's head is the stage branch itself (`20.0 → stage`,
  `stage → main`), merged with a merge commit, so the SHA tested is the SHA shipped; the body records it and `check-prs` warns when
  the head moved. Lost: a `release/<version>` branch with a release-notes commit (main would get a commit staging never tested, and
  `release` is in the default `protected_branches`, whose rule also blocks `release/…`); cherry-picking (what ships is not what was
  tested).
- **Release notes live in the PR body**, built from the `changelog.d/` fragments the promotion brings; no file is committed to
  `main` outside a PR. Under the flow, `CHANGELOG.md` is rendered in one PR to dev right before `promote TO=main` (the review:
  main and staging take no commits of their own; `docs/memory.md`). Lost: a
  `releases/<version>.md` file (it needs a commit on the stage branch, i.e. another PR, before every promotion).
- **Acceptance in staging is a person's word passed explicitly** (`ACCEPTED_BY=`), recorded in the PR with the tested SHA; the
  merge stays human. The harness cannot prove someone looked at staging; it proves the name and the SHA are written where the
  merger reads them. Never delegated, not even under `/epe-autopilot`.
- **The three stage branches are protected**, development too: change PRs land on it, so a direct push skips the cycle the same
  way. They are added to `protected_branches` at load time, not copied into it.
- **Hotfix back by PRs from `main`'s SHA** (`main → stage`, `main → 20.0`), not from the hotfix branch: a hotfix branch is often
  deleted on merge (GitHub's «delete branch on merge» would close the other PR). Each back-merge gets its own
  `backmerge/<stage>-<sha7>` branch at main's SHA (the review: a PR whose head is `main` cannot take a conflict fix, main is
  protected). «Missing» counts non-merge commits, so the merge commits a promotion leaves on `main` are not drift.
- **Found by the review, declared:** one `branch_flow` describes one repo. odoo-harness keeps its client repos nested and
  gitignored (`sh_repos/<client>/`, each with its own dev name); the recipes serve each one only with its own `harness.json`
  (`memory/inbox/2026-11-02-branch-flow-for-nested-client-repos.md`). The recipes are GitHub-only (`gh`).
- **Suites are the project's commands** (`branch_flow.checks`), run in the current checkout at the tested SHA: the project's
  environment (venv, Docker, `.env`) is there, not in a fresh worktree. An absent `checks` refuses; an explicit `[]` is declared in
  the PR. The validation is C-18's gate over each change folder the promotion brings.
- Exactly three stages. A two-stage project does not set `branch_flow` (today's behaviour is that one). Out of scope: deploying,
  tagging, server-side branch protection (the doc says how), a GitHub Action.
