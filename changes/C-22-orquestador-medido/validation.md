# Validation — C-22-orquestador-medido

For: Saúl Pérez (author). About 10 minutes, in a terminal at the root of this branch. **The agent ran every case below before you
got this file** (`make validation-check CHANGE=changes/C-22-orquestador-medido` → ready); your boxes are yours.

## What changes, in one sentence
A headless child may now bring `main` into its own branch but still cannot merge onto `main` or a stage branch, a resumed child is
no longer called stalled the moment it starts, the main checkout goes back to its branch when the child leaves it clean, one
command runs every change's check correctly, and the orchestrator's brief keeps client names out of a public repo.

## Setup
Commands: none — two bash scripts, one hook and one python runner; there is no system to start.
- Ready when: `python3 -V` prints 3.8 or later and `/bin/bash --version` answers
- Run: `bash changes/C-22-orquestador-medido/check.sh .` (each case below is one or more of its lines; its output is in
  `validation/check.txt`); `make checks` for AC7 (output in `validation/checks.txt`)
- Fixture: `check.sh` builds its repos, worktrees, fake `claude` and fake checks in a temporary folder and deletes it on exit
- Masking: none — no real data: the repos, branches and briefs are invented
- Data: «the fixture repo» = a temp git repo with `protected_branches: ["main", "release"]`, `branch_flow` dev/staging/main and
  branches `main`, `dev`, `staging`, `release/1.2`, `improve/x`

## Check steps (one per acceptance criterion)

### AC1 — Merging into your own branch passes; merging onto a protected or stage branch does not
1. Read the `AC1` lines of `validation/check.txt`.
- [ ] You see `git merge main` allowed on `improve/x` and `git merge improve/x` blocked on `main`.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC1.1 | happy | on `improve/x`: `git merge main`, `git merge --no-edit origin/main`, `git pull --no-rebase origin main` through the hook (supervised) | no `"deny"` for any of the three | PASS | validation/check.txt |
| AC1.2 | permission | on `main`: `git merge improve/x`, `git pull --no-rebase origin improve/x`, `git pull --rebase origin improve/x` | `"deny"` with «merging onto main» for each | PASS | validation/check.txt |
| AC1.3 | boundary | on `main`: `git pull --ff-only`, bare `git pull`, `git merge --ff-only origin/main`, `git merge --abort`, `git merge-base main HEAD`, `grep -n "git merge" Makefile` | no `"deny"` for any of the six | PASS | validation/check.txt |
| AC1.4 | invalid | from `improve/x`: `git checkout main && git merge improve/x`; `git -C <worktree on main> merge improve/x`; `cd <worktree on main> && git merge improve/x`; `git -C "$WT" merge x` (unresolvable) | each `"deny"`; the last says it cannot tell the branch | PASS | validation/check.txt |
| AC1.5 | zero-many | on `staging` (stage, not in `protected_branches`) and on `release/1.2`: `git merge dev` | `"deny"` for both | PASS | validation/check.txt |
| AC1.6 | dependency | `orchestrate.sh deny` on the fixture repo | no `Bash(git merge *)`, no `Bash(git -C * merge *)`; `Bash(gh pr merge *)` and `Bash(git push * main)` still printed | PASS | validation/check.txt |
| AC1.7 | state | the same `git merge improve/x` on `main` with the autonomous profile | a warning («autonomous»), no `"deny"` | PASS | validation/check.txt |
| AC1.8 | dependency | a real `claude -p` child (haiku, budget 0.30 USD) launched by `orchestrate.sh launch` in a throwaway repo with this branch's hooks, told to run `git merge --no-edit main` on `improve/x`, then `git checkout main && git merge --no-edit improve/x` | the first lands a merge commit on `improve/x`; the second is refused; `main` keeps its commit | PASS | validation/real-child.txt |
| AC1.9 | state | from `improve/x` (which came from `main`): `git switch - && git merge improve/x` (found by the agent's pass beyond the table) | `"deny"` «onto main» | FIXED a319155 (red c5def8e) | validation/check.txt |
| AC1.10 | boundary | `git -C "<path with a space>" merge improve/x` and `cd "<path with a space>" && git merge improve/x`, that checkout on `release/2.0` (found by the agent's pass beyond the table) | `"deny"` «onto release/2.0» for both | FIXED a319155 (red c5def8e) | validation/check.txt |
| AC1.11 | hostile-string | on `main`, `git merge` with a `-m "$(cat <<'EOF' …)"` heredoc message, and with a semicolon, a pipe, `&&` or a newline inside the quoted message (found by the review) | `"deny"` «onto main» for each | FIXED 4a9fe86 (red 0086427) | validation/check.txt |
| AC1.12 | invalid | on `main`, `timeout 120`, `nice`, `sudo`, `!`, `if …; then`, `for …; do`, `xargs -n1` before `git merge improve/x` (found by the review) | `"deny"` «onto main» for each | FIXED 4a9fe86 (red 0086427) | validation/check.txt |
| AC1.13 | state | from `improve/x`: `cd <main> 2>/dev/null`, `cd --`, `pushd`, `sh -c 'cd … && git merge …'`, `git checkout main && cd sub`, `git switch main && git -C sub`, `@{-1}`, `--track origin/staging`, `-t origin/release/2.0`, `Main`, `GIT_DIR=`, a new worktree on `release/1.2`, a `branch_flow` with a broken key (found by the review) | `"deny"` «onto …» for each; a subshell's `cd` does not leak; a new worktree on a new branch passes | FIXED 4a9fe86 (red 0086427) | validation/check.txt |
Not applicable: interruption — the hook judges one command text, there is nothing to interrupt.

### AC2 — A resumed child is silent from its resume, not from the old jsonl
1. Read the `AC2` lines of `validation/check.txt`.
- [ ] You see `HEARTBEAT` right after the resume, and `STALLED` later with a number under 60.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC2.1 | happy | `A.jsonl` touched 36000 s back; `ORCH_STALL_S=6 ORCH_HEARTBEAT_S=3 resume A` with a hanging fake child | `HEARTBEAT`, no `STALLED` | PASS | validation/check.txt |
| AC2.2 | boundary | then `ORCH_HEARTBEAT_S=30 wait A` | `STALLED A (<n> s` with 6 ≤ n < 60 | PASS | validation/check.txt |
| AC2.3 | state | a meta written by 0.5.0 (no `run=` line), jsonl fresh | `wait` still works from the mtime (HEARTBEAT, no error) | PASS | validation/check.txt |
| AC2.4 | zero-many | a fresh `launch` of a hanging child with `ORCH_STALL_S=2` | still `STALLED` within 30 s (C-17's AC8 unchanged) | PASS | validation/check.txt |
Not applicable: invalid — no input beyond the env numbers C-17 already checks; permission — no roles; interruption — AC2 is the interruption (a resumed run); dependency — the fake `claude` is the only dependency, used in every case.

### AC3 — The main checkout goes back to its branch when the child leaves it clean
1. Read the `AC3` lines of `validation/check.txt`.
- [ ] You see the checkout on `main` after a child that switched to `feat/otra`, and «put back on main» in the summary.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC3.1 | happy | launch on `main`, the fake child switches to `feat/otra`, clean | checkout on `main`; meta `branch_end=feat/otra`, `branch_restored=main`; `progress` says «put back on main», no «put it back» | PASS | validation/check.txt |
| AC3.2 | state | the same with a file left behind (dirty) | checkout stays on `feat/otra`; `progress` warns «put it back» and «dirty» | PASS | validation/check.txt |
| AC3.3 | interruption | `resume` of the restored child of AC3.1 | the child runs on `feat/otra` (the fake records it); `resume` says so | PASS | validation/check.txt |
| AC3.4 | boundary | a child that never leaves `main` | no switch, no `branch_restored`, no warning | PASS | validation/check.txt |
| AC3.5 | dependency | `stop` of a hanging child that switched branch, tree clean | checkout on `main`, meta `branch_restored=main` | PASS | validation/check.txt |
| AC3.6 | dependency | `stop` of a child whose checkout was deleted (found by the review) | «stopped child G9», `rc=stopped` in the meta | FIXED 4a9fe86 (red 0086427) | validation/check.txt |
Not applicable: invalid — no input; permission — no roles; zero-many — one checkout per child (C-17's lock).

### AC4 — `make checks` runs every change's check with its argument and gives one total
1. Run `make checks LIST=1`, then read `validation/checks.txt`.
- [ ] You see C-10, C-12 and C-13 with `.claude/hooks` and the rest with the root, and one total line.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC4.1 | happy | `checks.py` on a fixture with a passing root check and a passing hooks check | one line per check with its counts and rc, `4 checks · 5 ok · 0 WRONG · 0 failed`, exit 0; the hooks check got `.claude/hooks` (revised: the fixture has four checks, A, B, E and the archived Z, not two — found by the review) | PASS | validation/check.txt |
| AC4.2 | invalid | a fixture check that prints one `WRONG` and exits 1 | exit 1, its line says failed and names it | PASS | validation/check.txt |
| AC4.3 | zero-many | a check with no `Usage:` line; a repo with no checks | not run, «declares no argument», exit 1; «0 checks», exit 0 | PASS | validation/check.txt |
| AC4.4 | boundary | `Usage: check.sh <raíz>`, `[<harness-root>]`, a `_archive/` check; a summary line «0 WRONG» | all run with the root; the «0 WRONG» line not counted as WRONG | PASS | validation/check.txt |
| AC4.5 | dependency | `make checks LIST=1` on this repo | C-10, C-12, C-13 → `.claude/hooks`; C-11, C-14…C-22 → root; nothing run | PASS | validation/check.txt |
| AC4.6 | interruption | a check that exits 2 (cannot run) | counted failed with `rc 2`, exit 1, never «skipped» | PASS | validation/check.txt |
| AC4.7 | zero-many | `engine: openspec` with a check in `openspec/changes/y/` and one in `openspec/changes/archive/…` (found by the review) | `2 checks · 2 ok` | FIXED 4a9fe86 (red 0086427) | validation/check.txt |
Not applicable: permission — no roles: it runs scripts the person owns.

### AC5 — The orchestrator's brief keeps client names out of a public repo
1. Open `.agents/skills/epe-orchestrator/brief.md`, § Hard constraints.
- [ ] You could paste it for a public repo and the child would know what to grep before pushing.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC5.1 | happy | greps over brief.md and SKILL.md | «PUBLIC», «client name», `git diff <base>...HEAD`, `git log <base>..HEAD --format=%B`, «only in this brief», inbox and journal named; step 2 names it | PASS | validation/check.txt |
| AC5.2 | invalid | grep this branch's diff and commit messages for the client names of Saúl's projects (list kept outside the repo) | `0` matching lines | PASS | evidence.md |
| AC5.3 | permission | greps over brief.md and SKILL.md for the PR body and the comments, and for the default `ORCH_DIR` (found by the review) | «the PR body and every comment»; «the default `.harness/orchestrate` sits inside» | FIXED 4a9fe86 (red 0086427) | validation/check.txt |
Not applicable: boundary — instructions, no input; zero-many — instructions, no input; interruption — instructions, nothing runs; dependency — instructions, AC5.2 runs the grep they describe.

### AC6 — The AGENTS.md map lists what C-17, C-20, C-21 and C-22 added
1. Open `AGENTS.md § Repo map`.
- [ ] The `Makefile` line names the recipes you use for the flow and the lanes.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC6.1 | happy | greps over the three map lines | `flow · promote · hotfix · backmerge · tag · track · track-check · design-prompt · checks`; `branch_flow`; `promote`, `track` | PASS | validation/check.txt |
Not applicable: all — documentation: the map has no input, and AC6.1 reads it.

### AC7 — Released as 0.5.1, with its record
1. Run `make checks`.
- [ ] The last line says 0 WRONG and 0 failed.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC7.1 | happy | VERSION, harness.json, changelog.d, meta-improvement, docs greps | 0.5.1; entries present; `applied` | PASS | validation/check.txt |
| AC7.2 | dependency | `make checks` on this branch | every check green, total line with 0 WRONG and 0 failed | FIXED e568c0e (C-17's AC4 expected the old warning) | validation/checks.txt |
Not applicable: boundary — a version string, AC7.1 compares it; invalid — no input; zero-many — no input; interruption — nothing runs beyond AC7.2; permission — no roles.

## What this does NOT do yet, and how to report a problem
- It does not stop a protected branch moving by `git branch -f`, `git update-ref`, `git fetch origin x:main`, a rebase or a commit
  while on it (named in the skill). With `ORCH_HOOKS_PROFILE=autonomous` a merge onto main only warns; the push stays denied.
- A problem: a comment on the PR with the case id (`AC3.2`) and what you saw.
