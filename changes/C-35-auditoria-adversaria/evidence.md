# Evidence — C-35-auditoria-adversaria

Mode `test→impl`, decided by Saúl Pérez. A `tester` subagent wrote `check.sh` from `story.md` and `contract.md` only,
and it was committed as red (`3eab02d`). Four `implementer` subagents then made it green ticket by ticket, without
read access to the tests. The orchestrator re-ran every run itself and checked `git diff 3eab02d -- check.sh` (empty)
after each ticket.

| AC | What the cases prove | Result |
|---|---|---|
| AC1–AC2 | attended «plan approved» / «plan aprobado» records the normalized plan hash; `/epe-autopilot` · `/epe-orchestrator` record a delegation; headless (`sdk-cli`, attended `0`) records nothing; a statement is cut at 500 chars | ok (20 cases) |
| AC3 | `Status: APPROVED` without a record blocks; with a record passes; plan edited after approval blocks; reverted passes; delegation 1 h passes, 13 h blocks | ok (12) |
| AC4 | absolute path, `..`, path outside the changes folders blocked; a dangling pointer names the archived sibling; an archived approved plan passes | ok (10) |
| AC5 | autopilot description drops the ambiguous triggers; the skill says the delegation is the slash command | ok (4) |
| AC6–AC7 | profile flipped mid-session still blocks («next session»); harness.json union/intersection; unparseable falls back to the snapshot | ok (15) |
| AC8 | manifest-listed edit blocks in a project; the mother template is untouched | ok (5) |
| AC9 | writes to profile.env / settings / the ledger blocked in both profiles; reads pass | ok (28) |
| AC10 | `HARNESS_FAULT` makes each guard warn «crashed … NOT checked» | ok (5) |
| AC11–AC13 | bare push on main blocks, passes on feat/x; `python -c`, `node -e`, `$g`, aliases, GraphQL, curl, `--no-verify` block; four quoted-text false positives pass | ok (33) |
| AC14 | doctor warns on a missing ruleset (stub gh) and prints the `gh api` command; «could not check» offline; silent when protected | ok (4) |
| AC15 | string `blocked_commands` block; objects still work; a non-compiling entry fails doctor; `orchestrate.sh deny` reduces strings | ok (6) |
| AC16 | rm/clean/stash/checkout/restore: tracked vs untracked, dirty vs clean | ok (25) |
| AC17–AC18 | implementer shell writes into tests blocked; `test_config` counts as a test | ok (12) |
| AC19 | tdd-check: plain pass; `test:` with code fails; post-implementation test change fails unless evidence cites its sha | ok (8) |
| AC20 | pre-commit: supervised refuses, autonomous warns, docs-only silent | ok (6) |
| AC21 | harness-gates: manifest file from `feat/` fails, from `improve/` passes; tdd-check / validation-check per change folder; mvp lane skips | ok (10) |
| AC22 | `make closed` headings by default, `FULL=1` the document, «new in this branch» marker, guard-review-brief accepts both | ok (9) |
| AC23 | `javascript_tool` to an outside host blocks (also in `browser_batch`); DOM-only passes; lookalike hosts | ok (13) |
| AC24 | doctor's «IDE guards» section; Cursor says «no pre-edit gate» | ok (2) |
| AC25 | with `CLAUDECODE=1`, track / promote refused without a fresh statement naming the person, accepted with one | ok (15) |
| AC26 | 0.6.0, changelog fragment, meta-improvement applied, CLAUDE.md table, c22 reopened, public-clean | ok (8) |

**Numbers.**
- `check.sh`: red at `3eab02d` was 79 ok · 184 WRONG; now **263 ok · 0 WRONG**.
- `make checks`: **25 checks · 1979 ok · 2 WRONG**. Both WRONG are C-12 AC4/AC5, already red on `origin/main` before
  this change: the shell's `python3` is now 3.14.7, so «3.14-only syntax under the hook's python» compiles. Not
  touched here; recorded in the inbox (`2026-12-22-c12-python-314`).
- `scripts/harness-gates.py --base origin/main` on this branch: all gates pass.
- `make doctor`: everything checks out. It now warns that this repo's `main` has no ruleset.

**Citers of the old behaviour, updated in this change (assertions kept, fixtures or scope fixed):**
- C-10 cases 8/10 and C-29 AC2.6/AC5.4 asserted that `Status: APPROVED` alone opens the gate. Their fixtures now
  carry a delegation in the ledger.
- C-20 AC8's import allowlist gains `_approvals`, a local stdlib-only module like `_config`.
- C-24 AC5.3 was a scope guard of its own branch measured against `origin/main`. It now applies only on that branch.
- `scripts/checks.py` drops `CLAUDECODE` / attended / profile vars before running a check. Inside an agent they made
  C-20/C-21 behave as «run by an agent» (7 and 23 WRONG). A person's terminal never had them.

**Measured outside the fixtures.**
- A throwaway headless `claude -p` (Haiku, one turn) showed `CLAUDE_CODE_ENTRYPOINT=sdk-cli`,
  `CLAUDE_CODE_SESSION_ATTENDED=0`, and the slash-command prompt arriving raw (`"/demo please"`). The VS Code session
  had `claude-vscode` / `1`.
- The original audit probes, replayed against the new guard in this repo:
  - now blocked: `python3 -c` force push, `$g push`, the alias, GraphQL, curl, `rm -fr`, `git clean -fdx`,
    `git checkout -- .`;
  - false positive gone: `grep 'git push --force'` passes.

**Not verified.**
- Copilot's and Antigravity's real prompt payloads: `approvals.py` is registered, the payload shape is not measured.
- Cursor's `beforeSubmitPrompt` is not wired.
- The workflow has not run on GitHub yet; this PR is its first run.
- A forged ledger line through the shell still opens the gate: declared in CLAUDE.md.

**Declared limits that stay (see CLAUDE.md § Known limit, the c22 verdict, guard-browser's docstring):**
- local ref moves on main;
- `git config --edit`;
- heredocs fed to an interpreter;
- `find -delete`;
- URLs built at runtime in JS;
- the inconsistency that `sed -i src/` is blocked for the implementer while `perl -pi src/` passes (AC17.2 as written).
