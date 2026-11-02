# Validation — C-20-flujo-dev-staging-main

For: Saúl Pérez (author). About 15 minutes, in a terminal at the root of this branch. **The agent ran every case below before
you got this file** (`make validation-check CHANGE=changes/C-20-flujo-dev-staging-main` → ready); your boxes are yours.

## What changes, in one sentence
A project that sets `harness.json → branch_flow` gets its change PRs on the development branch, a promotion PR with its own gate
for staging and for production (`make promote`), a hotfix that must go back down before the next promotion (`make hotfix`, `make
backmerge`), a version tag on main (`make tag`), and `make check-prs` that knows which PR is which; without the key, nothing
changes.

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
| AC1.1 | happy | the fixture: `base` on `feat/x` and on `hotfix/y` | prints `20.0`; prints `main` | PASS | validation/check.txt |
| AC1.2 | zero-many | no `branch_flow`: `base`, `promote`, `hotfix`, `backmerge` | `main`; exit 2 «no branch_flow» for the other three | PASS | validation/check.txt |
| AC1.3 | invalid | `staging` missing; `dev` = `staging` = `x`; `"main": 3` | `status` exit 2 naming `staging`, the duplicate `x`, `main` | PASS | validation/check.txt |
| AC1.4 | dependency | a broken `branch_flow` while `guard-commands` reads it | still blocks `git push origin main`, no traceback | PASS | validation/check.txt |
| AC1.5 | boundary | `checks` absent (valid config) and `checks: "make test"` (a string, not a list) | `status` exit 0; exit 2 naming `checks` | PASS | validation/check.txt |
| AC1.6 | invalid | `"x"` and `"x "` as two stages; `my dev`, `-x`, `origin/main` as names (found by the review) | exit 2 «'x' is more than one stage»; «not a branch name» | FIXED c6d66a2 (red b799765) | validation/check.txt |
| AC1.7 | zero-many | no `branch_flow`, a repo whose only branch is `master` (found by the review: `base` printed a made-up `main`) | `base` prints `master` | FIXED c6d66a2 (red b799765) | validation/check.txt |
Not applicable: interruption — `base` and `status` only read git; permission — no roles: whoever runs git runs it.

### AC2 — The three branches take no direct push
1. Read the AC2 lines of `validation/check.txt`.
- [ ] You see four pushes blocked and four allowed, plus the `+stage` force push blocked.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC2.1 | happy | supervised, `protected_branches: ["main"]`: `git push origin 20.0`, `git push origin HEAD:stage`, `git push origin main` | each «BLOCKED» | PASS | validation/check.txt |
| AC2.2 | boundary | `git push -u origin feat/x`, `git push -u origin hotfix/y`, `git push origin feat/stage` | each exit 0, no «BLOCKED» | PASS | validation/check.txt |
| AC2.3 | permission | the same three under the autonomous profile | each «Warning (autonomous profile)», none «BLOCKED» | PASS | validation/check.txt |
| AC2.4 | dependency | `orchestrate.sh deny` with the fixture | lists `git push * 20.0` and `git push * *:stage` | PASS | validation/check.txt |
| AC2.5 | invalid | a dev branch with regex characters (`20.0` must not match `2000`) | `git push origin 2000` passes | PASS | validation/check.txt |
| AC2.6 | invalid | `git push origin +stage`, a force push by `+refspec` (found by the review) | «BLOCKED» | FIXED c6d66a2 (red b799765) | validation/check.txt |
Not applicable: zero-many — the stage list is always three; interruption — a hook answers one command at a time.

### AC3 — Promotion to staging: suites and the agent-run validation
1. Read the AC3 lines of `validation/check.txt`, and the body the fake `gh` received (printed under «AC3 body»).
- [ ] You see `Tested SHA:`, both changes and each check with its exit code.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC3.1 | happy | both validations ready, `checks: ["test ! -f .fail-check"]`, checkout at `origin/20.0` | exit 0; `gh pr create --base stage --head 20.0`; body with `Tested SHA: <sha>`, `C-1-a`, `C-2-b`, `test ! -f .fail-check` → exit 0 (revised: the check runs this command, not `true`; found by the review) | PASS | validation/check.txt |
| AC3.2 | invalid | `C-2-b/validation.md` with a `pending` case | exit 1 naming `C-2-b`; no `pr create` | PASS | validation/check.txt |
| AC3.3 | dependency | a `.fail-check` file makes the check fail | exit 1 naming `test ! -f .fail-check`; no `pr create` (revised: the check runs this command, not `false`; found by the review) | PASS | validation/check.txt |
| AC3.4 | interruption | checkout one commit behind `origin/20.0`; a modified tracked file | exit 1 with `git switch`/`git pull` hint; exit 1 «not clean» | PASS | validation/check.txt |
| AC3.5 | zero-many | `checks` absent; `checks: []`; nothing to promote (`stage` = `20.0`) | exit 1 asking for `checks`; exit 0 and body «no suite configured»; exit 0 «nothing to promote», no PR | PASS | validation/check.txt |
| AC3.6 | state | an open `20.0 → stage` PR already | prints its URL, no second `pr create` | PASS | validation/check.txt |
| AC3.7 | boundary | `DRY_RUN` (`--dry-run`) | body printed, no `pr create` | PASS | validation/check.txt |
| AC3.8 | state | a typo in an old change folder whose validation predates C-18 (found by the review) | exit 0; the folder listed «touched» | FIXED c6d66a2 (red b799765) | validation/check.txt |
| AC3.9 | invalid | a new change folder with no `validation.md`; then its story says `Validation: none — a docs-only change` (found by the review) | exit 1 «no validation.md»; then exit 0 naming the `none` | FIXED c6d66a2 (red b799765) | validation/check.txt |
| AC3.10 | dependency | promote from a worktree while the main checkout's working tree says `checks: []` and the committed one fails (found by the review) | exit 1 «check failed»: the gate is the tested SHA's | FIXED c6d66a2 (red b799765) | validation/check.txt |
| AC3.11 | boundary | run from `docs/`; `changes_dir: "./changes/"`; an OpenSpec `archive/2026-11-02-x` with a pending case (found by the review) | exit 1 naming the folder each time | FIXED c6d66a2 (red b799765) | validation/check.txt |
| AC3.12 | dependency | no `gh` on the `PATH`; a remote that deletes head branches on merge (found by the review) | exit 1 naming `gh` before any «running:»; a warning with «delete» | FIXED c6d66a2 (red b799765) | validation/check.txt |
| AC3.13 | happy | the body's merge command (found by the review: the Tested SHA was only a warning) | `--match-head-commit <sha of origin/20.0>` in the body | FIXED c6d66a2 (red b799765) | validation/check.txt |
Not applicable: permission — who may merge is the remote's (branch protection, `docs/branch-flow.md`); the script never merges.

### AC4 — Promotion to production: human acceptance, changelog, release notes
1. Read the AC4 lines of `validation/check.txt` and the «AC4 body».
- [ ] You see the release notes, «Accepted in staging by Ana Gómez», the tested SHA and «merge commit».

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC4.1 | happy | `--accepted-by "Ana Gómez" --version 1.4.0`, one fragment in `main..stage` | `gh pr create --base main --head stage`; body with the fragment's text, `Accepted in staging by Ana Gómez`, `Tested SHA: <sha of origin/stage>`, `1.4.0`, «merge commit» | PASS | validation/check.txt |
| AC4.2 | permission | no `--accepted-by`; `--accepted-by " "` | exit 1 «only a person accepts in staging» | PASS | validation/check.txt |
| AC4.3 | zero-many | no new fragment in `main..stage` (only `changelog.d/README.md` changed) | exit 1 naming `changelog.d/` | PASS | validation/check.txt |
| AC4.4 | dependency | `main` has a hotfix commit `stage` lacks | exit 1 «make backmerge first» | PASS | validation/check.txt |
| AC4.6 | permission | `ACCEPTED_BY` and `VERSION=9.9.9` exported by the shell, through `make promote` (found by the review) | «only a person»; with `ACCEPTED_BY=Ana` on the line, no `9.9.9` in the body | FIXED c6d66a2 (red b799765) | validation/check.txt |
| AC4.7 | hostile-string | `make promote` with a backtick and a quote in `ACCEPTED_BY` and `VERSION` (found by the review) | none of the `touch` files exists | FIXED f24a372 (red 63e8929) | validation/check.txt |
| AC4.8 | happy | `make promote TO=staging DRY_RUN=1`, `make hotfix SLUG=fix-mk`, `make backmerge DRY_RUN=1`, `make flow` in the fixture | each reaches the script («Promotion: 20.0 → stage», the branch, «nothing to do», «20.0 → stage → main») | FIXED c6d66a2 (red b799765) | validation/check.txt |
| AC4.5 | invalid | `--accepted-by` with a backtick and `$(id)` | the body holds `` `$(id)` `` literally, no `uid=` in it | PASS | validation/check.txt |
Not applicable: boundary — the gate is presence, not a quantity; interruption — the script writes nothing until `gh pr create`.

### AC5 — Hotfix from production, back to staging and development
1. Read the AC5 lines of `validation/check.txt`.
- [ ] You see the drift reported, two back-merge PRs opened, and then «nothing to do».

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC5.1 | happy | `hotfix fix-iva` | branch `hotfix/fix-iva` at `origin/main`'s SHA, no upstream; `base` → `main` | PASS | validation/check.txt |
| AC5.2 | state | the hotfix merged into `origin/main` (merge commit) | `status` exit 1: 1 commit missing from `stage`, 1 from `20.0`; `backmerge` → `--base stage --head main` and `--base 20.0 --head main` | PASS | validation/check.txt |
| AC5.3 | zero-many | both back-merges merged; then `backmerge` again | `status` exit 0, nothing missing; «nothing to do», no `pr create` | PASS | validation/check.txt |
| AC5.4 | invalid | `hotfix` with a dirty tree; slug `Fix IVA`; an existing branch name | exit 1 each («clean», «slug», «exists»); after the dirty one, no branch (revised: only the dirty case asserts the branch; found by the review) | PASS | validation/check.txt |
| AC5.5 | boundary | a promotion merged by squash (`stage` has a non-merge commit not in `20.0`) | `status` exit 1 naming `stage` → `20.0` drift | PASS | validation/check.txt |
| AC5.6 | dependency | an open `main → stage` PR already when `backmerge` runs | prints it, opens only `main → 20.0` | PASS | validation/check.txt |
| AC5.7 | state | each back-merge's head; then `stage` back-merged and `20.0` not yet (found by the review) | `backmerge/stage-<sha7>` on origin at main's SHA; `status` says `make backmerge`, not «squash» | FIXED c6d66a2 (red b799765) | validation/check.txt |
Not applicable: permission — the recipes open PRs; merging stays the person's; interruption — `hotfix` is one `git switch`.

### AC6 — `make check-prs` understands the stages
1. Read the AC6 lines of `validation/check.txt`.
- [ ] You see `feat/b` and `hotfix/c` with ✗ and the `gh pr edit` that fixes each, and the moved promotion with ⚠.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC6.1 | happy | the five PRs of the criterion | ✗ `gh pr edit <b> --base 20.0`; ✗ `gh pr edit <c> --base main`; both promotions named; ⚠ «moved past the tested SHA» on `stage → main` | PASS | validation/check.txt |
| AC6.2 | zero-many | no `branch_flow`, a PR `feat/a → main` behind main | today's lines: «behind main», no stage words | PASS | validation/check.txt |
| AC6.3 | invalid | a promotion PR with no `Tested SHA:` line | ⚠ «no Tested SHA» | PASS | validation/check.txt |
| AC6.4 | boundary | `feat/a → 20.0` one commit behind `20.0` | «1 commit(s) behind 20.0» | PASS | validation/check.txt |
| AC6.5 | dependency | `gh` missing from the `PATH` | exit 0 «Skipped (does not block)» | PASS | validation/check.txt |
| AC6.6 | invalid | `20.0 → main`, `stage → 20.0`, `main → 20.0` behind, a promotion and a change sharing `a.txt` (found by the review) | ✗ `gh pr edit 7 --base stage`; #8 not «a change PR»; #9 not «behind»; no `a.txt →` collision | FIXED c6d66a2 (red b799765) | validation/check.txt |
Not applicable: interruption — read-only; permission — reads what `gh` can see.

### AC7 — Skills and helpers open against the development branch
1. Run `grep -n "branch-flow.py base" .agents/skills/*/SKILL.md .agents/skills/epe-orchestrator/brief.md`.
- [ ] You see `epe-3-execute`, `epe-autopilot`, `epe-orchestrator` and its brief.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC7.1 | happy | `orchestrate.sh worktree c1 feat/x` in the fixture repo | the new branch at `20.0`'s SHA | PASS | validation/check.txt |
| AC7.2 | state | `tdd-check` on `feat/x` cut from `20.0` with a `test:` commit on `20.0` before it | the default `--since` is the merge-base with `20.0` (the old red is not counted) | PASS | validation/check.txt |
| AC7.3 | state | `worktrees.py` with a worktree whose branch is merged into `20.0` only | listed under «ZOMBIE» | PASS | validation/check.txt |
| AC7.4 | state | `check-journal`'s touched entries on `feat/x` when `20.0` is ahead of `main` with another memory entry | only `feat/x`'s entry | PASS | validation/check.txt |
| AC7.5 | happy | grep the skills, the brief, `install-hooks.sh`, `session-guard.py` | each names `branch-flow.py base` (or `base_refs`); `promote` says «never delegated» and «merge commit»; autopilot's «never» column names the acceptance | PASS | validation/check.txt |
| AC7.7 | state | after a back-merge, a worktree on `main` and `fix/fresh` cut from `origin/main`; a first-parent walk that fails (found by the review) | neither under «ZOMBIE», session-guard `[]`; `merged` → `(True, False)` | FIXED c6d66a2 (red b799765) | validation/check.txt |
| AC7.6 | zero-many | the same helpers without `branch_flow` | today's base (`main`) | PASS | validation/check.txt |
Not applicable: invalid — the helpers take no input of their own; boundary — a ref exists or not, there is no range; permission — no roles; interruption — read-only helpers;
dependency — git only, as before.

### AC8 — Written for any stack, portable, versioned
1. Open `docs/branch-flow.md`.
- [ ] You can tell, without asking, how your project would adopt it.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC8.1 | happy | grep the doc for configuration, the three kinds of PR, merge commit, hotfix, adoption, default branch, protection | `grep` finds `branch_flow`, `promote`, `merge commit`, `hotfix`, `backmerge`, `default branch`, `protection` | PASS | validation/check.txt |
| AC8.2 | dependency | the research note: Atlassian, Marketplace, GitHub flow, trunk-based, Gitflow, GitLab, Odoo.sh, each with a URL and `2026-11-02`; [VERIFIED] and [OPINION] | `grep` finds each name, a URL per source and `2026-11-02`, `[VERIFIED]` and `[OPINION]` | PASS | validation/check.txt |
| AC8.3 | boundary | `branch-flow.py` imports and `ast.parse(feature_version=(3, 8))`; check on `/bin/bash` 3.2 | no import outside the stdlib, `ast.parse` exit 0; the check's last line «0 WRONG» | PASS | validation/check.txt |
| AC8.4 | zero-many | AGENTS.md, skills README, `docs/epe-cycle.md`, `VERSION`, `harness.json`, `changelog.d/`, `memory/meta-improvements/` | each names the flow; 0.4.9 in both; fragment and meta `applied` | PASS | validation/check.txt |
Not applicable: invalid — documents people read; interruption — nothing runs; permission — no roles.

### AC9 — One flow
1. Read `docs/branch-flow.md § What it takes from Gitflow`.
- [ ] You see what was taken, what was left out and why, and it matches your decision.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC9.1 | happy | `status`; `base` on `feature/x`, `fix/y`, `hotfix/z`, `release/1.4.0` | exit 0 with `20.0 → stage → main`; `20.0`; `20.0`; `main`; `20.0` (revised: one flow, Saúl Pérez's decision of 2026-11-02) | PASS | validation/check.txt |
| AC9.2 | invalid | `{"model": "gitflow", "dev": "develop", "main": "main"}` | exit 2 `branch_flow.staging must` (revised: no `model` to validate) | PASS | validation/check.txt |
| AC9.3 | zero-many | `_config.flow` of a valid config; `grep -il 'gitflow\|release/'` over the code | keys exactly `dev`, `staging`, `main`, `checks`; no file listed (revised: no model at all) | PASS | validation/check.txt |
| AC9.4 | permission | supervised, `protected_branches: ["main"]`: a push to `release/1.4.0`, `feature/x`, `fix/y`, `hotfix/z` | none «BLOCKED» (revised: `release/*` is no stage) | PASS | validation/check.txt |
| AC9.5 | dependency | `orchestrate.sh deny` with the fixture | no `release/*` in it (revised: `release/*` is no stage) | PASS | validation/check.txt |
Not applicable: boundary — a config is valid or it is not; interruption — reading the config writes nothing.

### AC10 — The hotfix's back-merge is mandatory
1. Read the AC10 lines of `validation/check.txt`.
- [ ] You see both promotions refused until the hotfix reached staging and dev.

Removed: AC10.1 — the release branch as the staging stage is gone, by Saúl Pérez's decision (2026-11-02).
Removed: AC10.2 — same decision: no release branch to cut.
Removed: AC10.3 — same decision; `main` ahead of dev is now AC10.12.
Removed: AC10.4 — same decision: no release branch to finish; AC4.1 covers the release PR.
Removed: AC10.5 — same decision; AC4.2 covers the missing acceptance.
Removed: AC10.6 — same decision; AC4.3 covers the missing fragment.
Removed: AC10.7 — same decision; AC3.3 and AC3.4 cover the failing check and the wrong checkout.
Removed: AC10.8 — same decision; AC5.2 and AC5.3 cover the back-merge.
Removed: AC10.9 — same decision: no open release as a back-merge target.
Removed: AC10.10 — same decision: no release PR to classify; AC6.1 covers the kinds that remain.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC10.11 | happy | the hotfix back-merged to `stage` and `20.0`; `promote --to staging --dry-run` | exit 0 with `Promotion: 20.0 → stage` | PASS | validation/check.txt |
| AC10.12 | invalid | a hotfix merged into main, nobody has it; `promote --to staging`, `promote --to main` | exit 1 each with `make backmerge`; 0 `pr create` | PASS | validation/check.txt |
| AC10.13 | state | back-merged to `stage` only; `promote --to staging`; `backmerge` | exit 1 with `make backmerge` and `20.0`; 1 `pr create`, `--head backmerge/20.0-` | PASS | validation/check.txt |
Not applicable: boundary — a commit is missing or not, and the merge commits a promotion leaves are AC5.3's; zero-many — nothing
missing is AC5.3; interruption — it refuses before writing anything; permission — merging stays a person's; dependency — git
only, as before.

### AC11 — The version tag on main
1. Read the AC11 lines of `validation/check.txt`.
- [ ] You see `v2.1.0` created with its notes, and every refusal.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC11.1 | happy | `tag` after a release merged, no `VERSION`, a fragment with `· 2.1.0 ·` | annotated `v2.1.0` on origin at `origin/main`, message holds the fragment (revised: no version from a release branch) | PASS | validation/check.txt |
| AC11.2 | state | `tag` again; `tag --version 2.1.0` after new commits | exit 0 «nothing to tag»; exit 1 «exists» | PASS | validation/check.txt |
| AC11.3 | invalid | `--version nope`; no version anywhere | exit 1 `nope`; exit 1 `VERSION=` | PASS | validation/check.txt |
| AC11.4 | boundary | a `VERSION` file with `2.2.0`; then `5.0.0` in the file with both a `· 3.0.0 ·` and a `· 3.1.0 ·` | `v2.2.0`; `v3.1.0` (revised: the fragment's own case is AC11.1) | PASS | validation/check.txt |
| AC11.8 | boundary | `VERSION=` over a fragment; a fragment below the last tag; `· 11.0.0-rc1 ·`; `· 11.0.0 ·` beside it (found by the last pass) | `v10.5.0`; exit 1 `VERSION=`; `v11.0.0-rc1`; `v11.0.0` | FIXED 629a0ad (red f6a00c0) | validation/check.txt |
| AC11.9 | state | a floating `v1` at main's tip; a tag only on this machine; a failing local pre-push hook (found by the last pass) | still `v11.0.0`; exit 1 «only on this machine»; `v12.0.0` on origin | FIXED 629a0ad (red f6a00c0) | validation/check.txt |
| AC11.10 | hostile-string | a fragment line starting with `#`; `VERSION=7.7.7` exported in the shell (found by the last pass) | the line stays in the message; no `v7.7.7` | FIXED 629a0ad (red f6a00c0) | validation/check.txt |
| AC11.5 | zero-many | `--dry-run`; no `branch_flow` | prints `v…`, no tag on origin; exit 2 «no branch_flow» | PASS | validation/check.txt |
| AC11.6 | dependency | origin rejects the push (a read-only remote) | exit 1, and no local tag left behind | PASS | validation/check.txt |
| AC11.7 | happy | `status` with commits on `main` since the tag | names the tag and the count, `make tag`, and that note alone keeps exit 0 | PASS | validation/check.txt |
Not applicable: interruption — a tag and its push are one step, and AC11.6 covers the failed push; permission — who may push tags
is the remote's.

### AC12 — Written, with the choice explained
1. Open `docs/branch-flow.md`.
- [ ] You find the flow, the «legacy» warning and what was taken from Gitflow and what not.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC12.1 | happy | grep the doc, the skill, the research note, AGENTS.md and `epe-3-execute` | `What it takes from Gitflow`, `legacy`, `make tag`, `support/`, `release/`, `feature/`, `hotfix/`, no `"model"`; `git flow init`, your decision, `2026-11-02`; `feature/` (revised: one flow, not two variants) | PASS | validation/check.txt |
| AC12.2 | invalid | `git diff origin/main... \| grep -iE` over the known client names | 0 lines | PASS | validation/names.txt |
| AC12.3 | state | the same search over the branch's history, `git log -p origin/main..HEAD` (found by the last pass) | 0 lines | ESCALATED PR #14 comment: 3 lines in two old commits; removing them needs a force push or a squash, which is Saúl Pérez's call | validation/names.txt |
Not applicable: boundary — documents people read; zero-many — one doc; interruption — nothing runs; permission — no roles;
dependency — the sources are dated, not fetched by the check.

## What it does NOT do yet
- It does not deploy or publish a release: the promotion PR is where it stops; merging stays a person's. `make tag` tags `main`
  once a person has merged.
- It does not set branch protection on the remote: `docs/branch-flow.md` says how, in the remote's own settings.
- It does not prove someone looked at staging: it records the name given and the SHA accepted, where the merger reads them.
