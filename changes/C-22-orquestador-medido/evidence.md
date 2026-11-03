# Evidence — C-22-orquestador-medido

## Baseline (main fdb5874, 0.5.0)
The 12 existing checks, each with the right argument: **1178 ok, 0 WRONG**, all exit 0.

## Red before green
- `test(C-22)` 412ea28, `check.sh .` on 0.5.0 code: **76 WRONG, 32 ok**, exit 1. The 32 ok prove nothing new; they are of five
  kinds.
  - Regression guards: AC1.1, AC1.3 and AC1.4's «back to your branch», merges that must keep passing.
  - The deny lines that stay (AC1.6).
  - C-17's behaviour, unchanged: AC2.3 and AC2.4.
  - What 0.5.0 already did or wrote: AC3.1 `branch_end`, AC3.2–AC3.4, AC3.3's branch, AC5.1 «inbox» and AC6.1 «orchestrate».
  - The negative halves of AC4 (AC4.3 «not run», AC4.5 «LIST runs nothing», AC4.6 «never skipped»).

  The review tightened AC3.3, AC4.1 and AC5.1 so they cannot pass vacuously.
- Fixture correction in the green commit: the AC1 repo gained an `origin` remote, so `git merge --ff-only origin/main` is a
  remote's copy. It also gained a `feature/main` branch and a case that blocks it: a local branch whose name ends in `/main`
  is not main.
- The agent's pass beyond the table found **2 defects**, rows AC1.9 and AC1.10: `git switch -` was not followed, and a quoted
  `-C` or `cd` path with a space was not parsed. Red c5def8e (3 WRONG), fixed in a319155.

## Review (one round, three finders: correctness, security/bypass, criteria/tests; the agent as gate)
20 raw findings, 17 after dedupe: **16 confirmed and fixed** (red 0086427, 37 WRONG; fix 4a9fe86), **1 rejected** to
`memory/closed/2026-11-03-c22-merge-rule-false-positives.md`, and the passes left named in the skill and in
`memory/closed/2026-11-03-c22-merge-rule-limits.md` (deferred).

Confirmed and fixed:
- **High: two merges onto main that the first parser let through.** A `-m "$(cat <<'EOF' …)"` heredoc message or a separator
  inside a quoted message hid the source. So did a wrapper or keyword before `git` (`timeout`, `nice`, `sudo`, `!`, `if`,
  `for`, `xargs`). The fix reads the command quote-aware and strips the wrappers and keywords.
- **Medium: changes of directory or branch the hook did not follow:**
  - `cd` with redirects or `--`, `pushd`, and `sh -c 'cd …'`;
  - a checkout, then `cd sub`;
  - `--track`, `-t` and `@{-1}`.
- **Medium: `finish_checkout` under `set -e`.** A checkout deleted before `stop` left no end recorded.
- **Medium (privacy): the brief did not grep the PR body or the review comments** before they go out.
- **Medium: two test cases could pass vacuously,** AC3.3 and AC4.1.
- **Low:**
  - `GIT_DIR=` before `git`;
  - branch names in another case;
  - the stages of a `branch_flow` with a broken key;
  - openspec's `archive/` folder in `checks.py`;
  - the default `ORCH_DIR` sitting inside the main checkout;
  - `epe-autopilot`'s «never merge», which contradicted the brief;
  - `docs/branch-flow.md`;
  - this file's list of what passed in the red;
  - AC4.1's Expected (revised).

Rejected: `git merge FETCH_HEAD` and `--continue` on main, which the hook cannot read. The worktree-add half of that finding
was fixed.

Re-checked after the fix: the security finder's 55 payloads give 53 BLOCK and 2 PASS, and both PASS are named limits
(`… | xargs git merge`, `cherry-pick`).

## Green
- `bash changes/C-22-orquestador-medido/check.sh .`: **150/150 ok**, exit 0 (`validation/check.txt`); 111/111 before the review.
- `make checks` after the review: **13 checks · 1327 ok · 0 WRONG · 0 failed** (`validation/checks.txt`). The first run on the green
  commit found **C-17 AC4 WRONG**: its summary expected the old «ended on feat/otra» warning. Under C-22 that checkout is put
  back, so the case now expects «left it clean on feat/otra». C-17 is 211/211; it was 212, and the dropped case is the one
  that expected `Bash(git merge *)` in the deny list.
- Beyond the table, 15 more attempts against the hook, all as expected after a319155. Blocked:
  - `bash -c "git checkout main && git merge improve/x"`
  - `(cd <main> && git merge …)`
  - `git -c k=v merge …` and `git --no-pager merge …`
  - `git merge -m "msg" improve/x`
  - `git merge --continue` on main
  - `git pull origin improve/x:main`

  Allowed:
  - `git merge -m "sync" origin/main` on main
  - `git pull origin main` and `git fetch origin && git merge origin/main` on improve/x
  - `git checkout -b nueva && git merge main`
  - `git log --oneline | grep merge` on main
- **One real headless child** (AC1.8, `validation/real-child.txt`): Claude Code 2.1.317, haiku, 0.01 USD, 3 turns. Launched with
  `orchestrate.sh launch` in a throwaway repo that holds this branch's hooks. `git merge --no-edit main` on `improve/x` made
  the merge commit fda745a. `git checkout main && git merge --no-edit improve/x` was **refused by the hook** with its reason,
  and `main` stayed at fbe8eb4. The workspace was untrusted («Ignoring 24 permissions.allow entries»), and the hooks of
  `.claude/settings.json` ran anyway.
- `make skills-check`: 20 skills · 0 errors · `make doctor`: everything checks out · `py_compile` and `bash -n` clean.
- AC5.2: this branch's `git diff main` and `git log main..HEAD --format=%B`, grepped for the client names of Saúl's projects
  (the list lives outside this repo): **0** matching lines, before the push.

## Per criterion
| AC | Cases | Result |
|---|---|---|
| AC1 merge into own branch passes, onto protected/stage blocked | AC1.1–AC1.10 | ✅ (AC1.9, AC1.10 FIXED) |
| AC2 silence from the resume | AC2.1–AC2.4 | ✅ `STALLED A (6 s)` after the resume, not 36000 |
| AC3 checkout put back | AC3.1–AC3.5 | ✅ |
| AC4 `make checks` | AC4.1–AC4.6 | ✅ |
| AC5 public-repo brief | AC5.1–AC5.2 | ✅ |
| AC6 AGENTS.md map | AC6.1 | ✅ |
| AC7 0.5.1 and its record | AC7.1–AC7.2 | ✅ |
