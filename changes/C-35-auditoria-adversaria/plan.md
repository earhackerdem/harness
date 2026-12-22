# Plan — C-35-auditoria-adversaria

Status: APPROVED
Approved: 2026-12-21, by Saúl Pérez (author): «plan approved, usa test→impl», under the standing authorization to take harness improvements first (push and PR; he merges).

## Goal
Every gate that stands for a person's decision checks something the agent cannot produce on its own: a prompt the person
typed, the session's starting configuration, git, or the server. Where that is impossible, the limit is declared.

## Design, in one paragraph per mechanism
- **Approvals ledger** (`.claude/hooks/approvals.py`, new, UserPromptSubmit). It only writes when the session is
  attended (measured: headless `claude -p` has `CLAUDE_CODE_ENTRYPOINT=sdk-cli` and `CLAUDE_CODE_SESSION_ATTENDED=0`,
  VS Code has `claude-vscode` and `1`). The ledger lives in `<git common dir>/harness/approvals.jsonl`, so it is
  local, shared by worktrees and never committed. `gate-plan` hashes the plan without its `Status:` and `Approved:`
  lines and looks the hash up, so the agent can still flip the Status line after the person's prompt. A
  `/epe-autopilot` or `/epe-orchestrator` prompt records a 12 h delegation, which also covers the orchestrator's
  headless children.
- **Session snapshot** (`_config.py`, `_profile.py`; written by `profile.py` at SessionStart into
  `<tmp>/harness-session-<sid>.json`). Mid-session the profile is frozen and `harness.json` can only get stricter.
  This uses the same per-session tmp-file pattern as `guard-git-add`'s snapshot.
- **Harness-owned files**: the set comes from `.agents/harness-manifest.json` (already there in projects; the
  template has none, so the mother is untouched). `gate-plan` covers Edit/Write. CI (`harness-gates.py`) catches
  what Bash wrote.
- **`guard-commands`**: rules now run on the quote-aware words (`shell_commands`, already used by the C-22 merge
  rule) instead of the regex `segments()`, so text inside quotes is data. The exception is inline code passed to an
  interpreter or shell (`-c`/`-e`, `eval`), which is read as code. Added: bare push on a protected branch (reusing
  `_git_call`'s branch tracking), aliases, GraphQL/curl merges, `--no-verify`, destructive rm/clean/restore/stash with
  `git ls-files` / `git diff` to tell tracked or dirty paths, string `blocked_commands`, and the role-write forms
  AC17 lists.
- **Git and CI as the net for whatever Bash wrote**: a `pre-commit` git hook (install-hooks) and
  `.github/workflows/harness-gates.yml` running `scripts/harness-gates.py`. Both read git, so they see what the edit
  hooks cannot.
- **Loud failure**: one wrapper in `_harness.py` (`guarded(main, name)`) used by every PreToolUse guard. It replaces
  the silent `except: exit 0`, keeping «never break the flow» but no longer in silence.

## What gets touched
`.claude/hooks/`: `approvals.py` (new), `_harness.py`, `_config.py`, `_profile.py`, `profile.py`, `gate-plan.py`,
`guard-commands.py`, `guard-tests.py`, `guard-browser.py`, `guard-review-brief.py`, `_memory.py` (closed headings).
`scripts/`: `tdd-check.py`, `doctor.sh`, `install-hooks.sh`, `orchestrate.sh` (`deny`), `track.py`,
`branch-flow.py`, `harness-gates.py` (new), `harness-sync.py` (ships the workflow), Makefile (`closed FULL=`).
Hook configs: `.claude/settings.json`, `.github/hooks/guardrails.json`, `.cursor/hooks/session-start.py`, the
Antigravity adapter's event map if it lists UserPromptSubmit. `.github/workflows/harness-gates.yml` (new, shipped).
Skills: `epe-2-plan`, `epe-autopilot` (description), `epe-orchestrator`, `epe-6-archive` (openspec archive path),
`epe-4-review` (closed headings). Docs: `CLAUDE.md`, `AGENTS.md`, `docs/ides.md`, `docs/memory.md`. Release files.

## What does NOT get touched
The merge rule's logic (C-22), the profiles' meaning (D4: still two values, supervised blocks), the EPE phases, the
product layer, OpenSpec's engine, the board, `stamp.py`/trailers, mutation. No GitHub settings are changed.

## Decisions affected
- **D4** (profiles): meaning unchanged. Freezing the profile per session gets added as an amendment line in the same
  PR.
- **D11** (tester/implementer): `tdd-check` gets stricter (AC19); the same PR adds an amendment line.
- **CLAUDE.md «On any error, hooks exit 0»** becomes «they exit 0 and say so» (AC10).
- **Closed `c22-merge-rule-limits`** gets reopened (↩️ new evidence: a bare `git push` on main passed the guard,
  probed 2026-12-21). **Closed `c19-browser-runner-bash-writes`**: its reopen condition («a Bash-write gate exists for
  any role») is partly met by AC17. Its entry gets updated, not silently left as is.

## Assumptions, verified 2026-12-21
- The UserPromptSubmit payload has `prompt`, `session_id`, `transcript_path`, `permission_mode`, `cwd`. The
  attended/entrypoint env vars are visible to hooks: measured with a throwaway `claude -p` (Haiku, one turn) in the
  scratchpad, and in this VS Code session.
- `.agents/harness-manifest.json` lists files with `sha256`; the mother has no manifest (`ls`).
- `tabs_create_mcp` takes no URL (tool schema); `javascript_tool` takes `text`.
- Baseline `make checks` on `origin/main` (0.5.13): 24 checks · 1716 ok · **2 WRONG, both in C-12** (AC4/AC5: the
  system python is now 3.14, so «3.14-only syntax under the hook's python» compiles). That predates this change, and
  `evidence.md` will name it rather than count it as green.

## Tests: one per criterion (`check.sh`, `# Usage: check.sh <harness root>`)
One `check.sh` that builds a throwaway git repo per scenario (a copy of the hooks plus a minimal `harness.json`) and
feeds hook payloads, as C-17/C-22 do. The cases are the literal commands and paths in each AC, with expected
BLOCK/WARN/ALLOW or exit code. The env vars of AC1/AC2 are set per case. AC21 runs `harness-gates.py` on a fixture
repo with a crafted history. AC26 has the usual release and public-clean lines.

## Execution
- **Mode — decided by Saúl Pérez: `test→impl`.** Was: `test→impl`, where a `tester` subagent writes `check.sh` from this story only and
  never sees the implementation. Recommended, because the whole change is about not grading your own homework; it
  costs a second agent. The alternative is `single`, where I write the red myself as a `test:` commit.
- Branch `improve/auditoria-adversaria`, from `origin/main` (0.5.13). One PR. Commits per ticket, so the PR can be
  read commit by commit.

## Tickets
1. T1 ledger + gate (AC1–AC5) · 2. T2 snapshot, manifest guard, loud failure (AC6–AC10) · 3. T3 guard-commands
(AC11–AC13, AC15–AC17) · 4. T4 tests proof: test_config, tdd-check, pre-commit (AC18–AC20) · 5. T5 CI + doctor
(AC14, AC21, AC24) · 6. T6 closed headings + browser (AC22–AC23) · 7. T7 named approvals (AC25) · 8. T8 docs, decisions,
closed verdicts, release (AC26).

## Risks
- **The ledger blocks in-flight approved plans after the update.** The fix is one «plan approved» from the person,
  and the gate's message says so. GlobalHealth's active pointer is already dangling.
- **Moving the rules onto quote-aware words could change what C-17/C-20/C-22's checks expect.** Those checks are
  the regression net; any case they flip gets reported, not «fixed» by editing the check.
- **A determined agent can still forge the ledger through the shell.** That is now a deliberate forgery the
  transcript shows, not a line in a plan. Declared in CLAUDE.md § Known limit.
- **The shipped workflow changes every project's CI.** It only runs harness scripts (python + git) and skips when
  no change folder is touched.
