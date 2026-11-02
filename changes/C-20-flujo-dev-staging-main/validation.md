# Validation — C-20-flujo-dev-staging-main

For: Saúl Pérez (author). About 15 minutes, in a terminal at the root of this branch. **The agent ran every case below before
you got this file** (`make validation-check CHANGE=changes/C-20-flujo-dev-staging-main` → ready); your boxes are yours.

## What changes, in one sentence
A project that sets `harness.json → branch_flow` gets its change PRs on the development branch, a promotion PR with its own gate
for staging and for production (`make promote`), a hotfix that goes back down (`make hotfix`, `make backmerge`), and
`make check-prs` that knows which PR is which; without the key, nothing changes.

## Setup
Commands: none — scripts over git; there is no system to start.
- Ready when: `git --version` prints 2.23 or later (`git switch`) and `python3 -V` prints 3.8 or later
- Run: `bash changes/C-20-flujo-dev-staging-main/check.sh .` (each case below is one or more of its lines; its output is in
  `validation/check.txt`)
- Fixture: `check.sh` builds a temporary repo with a local bare `origin`, the branches `20.0`, `stage` and `main`, two change
  folders and a fake `gh` that records its arguments; it deletes all of it on exit
- Masking: none — no real data: branch names copy odoo-harness's shape, everything else is invented
- Data: «the fixture» = `branch_flow: {"dev": "20.0", "staging": "stage", "main": "main", "checks": [...]}`; «the script» =
  `scripts/branch-flow.py`; «a promotion PR» = a PR whose head is a stage branch

## Check steps (one per acceptance criterion)

### AC1 — Configuration, off by default
1. Run `python3 scripts/branch-flow.py base` here (the mother has no `branch_flow`).
- [ ] You see `main`.
2. Run `make flow`.
- [ ] You see that there is no `branch_flow` (exit 2).

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC1.1 | happy | the fixture: `base` on `feat/x` and on `hotfix/y` | prints `20.0`; prints `main` | pending | validation/check.txt |
| AC1.2 | zero-many | no `branch_flow`: `base`, `promote`, `hotfix`, `backmerge` | `main`; exit 2 «no branch_flow» for the other three | pending | validation/check.txt |
| AC1.3 | invalid | `staging` missing; `dev` = `staging` = `x`; `"main": 3` | `status` exit 2 naming `staging`, the duplicate `x`, `main` | pending | validation/check.txt |
| AC1.4 | dependency | a broken `branch_flow` while `guard-commands` reads it | still blocks `git push origin main`, no traceback | pending | validation/check.txt |
| AC1.5 | boundary | `checks` absent (valid config) and `checks: "make test"` (a string, not a list) | `status` exit 0; exit 2 naming `checks` | pending | validation/check.txt |
Not applicable: interruption — `base` and `status` only read git; permission — no roles: whoever runs git runs it.

### AC2 — The three branches take no direct push
1. Read the AC2 lines of `validation/check.txt`.
- [ ] You see three pushes blocked and two allowed.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC2.1 | happy | supervised, `protected_branches: ["main"]`: `git push origin 20.0`, `git push origin HEAD:stage`, `git push origin main` | each «BLOCKED» | pending | validation/check.txt |
| AC2.2 | boundary | `git push -u origin feat/x`, `git push -u origin hotfix/y`, `git push origin feat/stage` | each exit 0, no «BLOCKED» | pending | validation/check.txt |
| AC2.3 | permission | the same three under the autonomous profile | each «Warning (autonomous profile)», none «BLOCKED» | pending | validation/check.txt |
| AC2.4 | dependency | `orchestrate.sh deny` with the fixture | lists `git push * 20.0` and `git push * *:stage` | pending | validation/check.txt |
| AC2.5 | invalid | a dev branch with regex characters (`20.0` must not match `2000`) | `git push origin 2000` passes | pending | validation/check.txt |
Not applicable: zero-many — the stage list is always three; interruption — a hook answers one command at a time.

### AC3 — Promotion to staging: suites and the agent-run validation
1. Read the AC3 lines of `validation/check.txt`, and the body the fake `gh` received (printed under «AC3 body»).
- [ ] You see `Tested SHA:`, both changes and each check with its exit code.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC3.1 | happy | both validations ready, `checks: ["true"]`, checkout at `origin/20.0` | exit 0; `gh pr create --base stage --head 20.0`; body with `Tested SHA: <sha>`, `C-1-a`, `C-2-b`, `true → exit 0` | pending | validation/check.txt |
| AC3.2 | invalid | `C-2-b/validation.md` with a `pending` case | exit 1 naming `C-2-b`; no `pr create` | pending | validation/check.txt |
| AC3.3 | dependency | `checks: ["false"]` | exit 1 naming `false`; no `pr create` | pending | validation/check.txt |
| AC3.4 | interruption | checkout one commit behind `origin/20.0`; a modified tracked file | exit 1 with `git switch`/`git pull` hint; exit 1 «not clean» | pending | validation/check.txt |
| AC3.5 | zero-many | `checks` absent; `checks: []`; nothing to promote (`stage` = `20.0`) | exit 1 asking for `checks`; exit 0 and body «no suite configured»; exit 0 «nothing to promote», no PR | pending | validation/check.txt |
| AC3.6 | state | an open `20.0 → stage` PR already | prints its URL, no second `pr create` | pending | validation/check.txt |
| AC3.7 | boundary | `DRY_RUN` (`--dry-run`) | body printed, no `pr create` | pending | validation/check.txt |
Not applicable: permission — who may merge is the remote's (branch protection, `docs/branch-flow.md`); the script never merges.

### AC4 — Promotion to production: human acceptance, changelog, release notes
1. Read the AC4 lines of `validation/check.txt` and the «AC4 body».
- [ ] You see the release notes, «Accepted in staging by Ana Gómez», the tested SHA and «merge commit».

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC4.1 | happy | `--accepted-by "Ana Gómez" --version 1.4.0`, one fragment in `main..stage` | `gh pr create --base main --head stage`; body with the fragment's text, `Accepted in staging by Ana Gómez`, `Tested SHA: <sha of origin/stage>`, `1.4.0`, «merge commit» | pending | validation/check.txt |
| AC4.2 | permission | no `--accepted-by`; `--accepted-by " "` | exit 1 «only a person accepts in staging» | pending | validation/check.txt |
| AC4.3 | zero-many | no new fragment in `main..stage` (only `changelog.d/README.md` changed) | exit 1 naming `changelog.d/` | pending | validation/check.txt |
| AC4.4 | dependency | `main` has a hotfix commit `stage` lacks | exit 1 «make backmerge first» | pending | validation/check.txt |
| AC4.5 | invalid | `--accepted-by` with a backtick and `$(id)` | the body holds `` `$(id)` `` literally, no `uid=` in it | pending | validation/check.txt |
Not applicable: boundary — the gate is presence, not a quantity; interruption — the script writes nothing until `gh pr create`.

### AC5 — Hotfix from production, back to staging and development
1. Read the AC5 lines of `validation/check.txt`.
- [ ] You see the drift reported, two back-merge PRs opened, and then «nothing to do».

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC5.1 | happy | `hotfix fix-iva` | branch `hotfix/fix-iva` at `origin/main`'s SHA, no upstream; `base` → `main` | pending | validation/check.txt |
| AC5.2 | state | the hotfix merged into `origin/main` (merge commit) | `status` exit 1: 1 commit missing from `stage`, 1 from `20.0`; `backmerge` → `--base stage --head main` and `--base 20.0 --head main` | pending | validation/check.txt |
| AC5.3 | zero-many | both back-merges merged; then `backmerge` again | `status` exit 0, nothing missing; «nothing to do», no `pr create` | pending | validation/check.txt |
| AC5.4 | invalid | `hotfix` with a dirty tree; slug `Fix IVA`; an existing branch name | exit 1 each, no branch created | pending | validation/check.txt |
| AC5.5 | boundary | a promotion merged by squash (`stage` has a non-merge commit not in `20.0`) | `status` exit 1 naming `stage` → `20.0` drift | pending | validation/check.txt |
| AC5.6 | dependency | an open `main → stage` PR already when `backmerge` runs | prints it, opens only `main → 20.0` | pending | validation/check.txt |
Not applicable: permission — the recipes open PRs; merging stays the person's; interruption — `hotfix` is one `git switch`.

### AC6 — `make check-prs` understands the stages
1. Read the AC6 lines of `validation/check.txt`.
- [ ] You see `feat/b` and `hotfix/c` with ✗ and the `gh pr edit` that fixes each, and the moved promotion with ⚠.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC6.1 | happy | the five PRs of the criterion | ✗ `gh pr edit <b> --base 20.0`; ✗ `gh pr edit <c> --base main`; both promotions named; ⚠ «moved past the tested SHA» on `stage → main` | pending | validation/check.txt |
| AC6.2 | zero-many | no `branch_flow`, a PR `feat/a → main` behind main | today's lines: «behind main», no stage words | pending | validation/check.txt |
| AC6.3 | invalid | a promotion PR with no `Tested SHA:` line | ⚠ «no Tested SHA» | pending | validation/check.txt |
| AC6.4 | boundary | `feat/a → 20.0` one commit behind `20.0` | «1 commit(s) behind 20.0» | pending | validation/check.txt |
| AC6.5 | dependency | `gh` missing from the `PATH` | exit 0 «Skipped (does not block)» | pending | validation/check.txt |
Not applicable: interruption — read-only; permission — reads what `gh` can see.

### AC7 — Skills and helpers open against the development branch
1. Run `grep -n "branch-flow.py base" .agents/skills/*/SKILL.md .agents/skills/epe-orchestrator/brief.md`.
- [ ] You see `epe-3-execute`, `epe-autopilot`, `epe-orchestrator` and its brief.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC7.1 | happy | `orchestrate.sh worktree c1 feat/x` in the fixture repo | the new branch at `20.0`'s SHA | pending | validation/check.txt |
| AC7.2 | state | `tdd-check` on `feat/x` cut from `20.0` with a `test:` commit on `20.0` before it | the default `--since` is the merge-base with `20.0` (the old red is not counted) | pending | validation/check.txt |
| AC7.3 | state | `worktrees.py` with a worktree whose branch is merged into `20.0` only | listed under «ZOMBIE» | pending | validation/check.txt |
| AC7.4 | state | `check-journal`'s touched entries on `feat/x` when `20.0` is ahead of `main` with another memory entry | only `feat/x`'s entry | pending | validation/check.txt |
| AC7.5 | happy | grep the skills, the brief, `install-hooks.sh`, `session-guard.py` | each names `branch-flow.py base` (or `base_refs`); `promote` says «never delegated» and «merge commit»; autopilot's «never» column names the acceptance | pending | validation/check.txt |
| AC7.6 | zero-many | the same helpers without `branch_flow` | today's base (`main`) | pending | validation/check.txt |
Not applicable: invalid — the helpers take no input of their own; boundary — a ref exists or not, there is no range; permission — no roles; interruption — read-only helpers;
dependency — git only, as before.

### AC8 — Written for any stack, portable, versioned
1. Open `docs/branch-flow.md`.
- [ ] You can tell, without asking, how your project would adopt it.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC8.1 | happy | grep the doc for configuration, the three kinds of PR, merge commit, hotfix, adoption, default branch, protection | `grep` finds `branch_flow`, `promote`, `merge commit`, `hotfix`, `backmerge`, `default branch`, `protection` | pending | validation/check.txt |
| AC8.2 | dependency | the research note: Atlassian, Marketplace, GitHub flow, trunk-based, Gitflow, GitLab, Odoo.sh, each with a URL and `2026-11-02`; [VERIFIED] and [OPINION] | `grep` finds each name, a URL per source and `2026-11-02`, `[VERIFIED]` and `[OPINION]` | pending | validation/check.txt |
| AC8.3 | boundary | `branch-flow.py` imports and `ast.parse(feature_version=(3, 8))`; check on `/bin/bash` 3.2 | no import outside the stdlib, `ast.parse` exit 0; the check's last line «0 WRONG» | pending | validation/check.txt |
| AC8.4 | zero-many | AGENTS.md, skills README, `docs/epe-cycle.md`, `VERSION`, `harness.json`, `changelog.d/`, `memory/meta-improvements/` | each names the flow; 0.4.9 in both; fragment and meta `applied` | pending | validation/check.txt |
Not applicable: invalid — documents people read; interruption — nothing runs; permission — no roles.

## What it does NOT do yet
- It does not deploy, tag or publish a release: the promotion PR is where it stops; merging stays a person's.
- It does not set branch protection on the remote: `docs/branch-flow.md` says how, in the remote's own settings.
- It does not prove someone looked at staging: it records the name given and the SHA accepted, where the merger reads them.
