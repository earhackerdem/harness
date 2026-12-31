# Interface contract — C-35

The tester writes `check.sh` from `story.md` and this file only. The implementer meets this file. Behaviour is
observed from outside: hook stdout/exit, files on disk, script exit codes. Paths are relative to a repo root `R`.

## Calling a hook
`python3 R/.claude/hooks/<hook>.py < payload.json`, with cwd = the repo, and the profile from `HARNESS_PROFILE`
(`supervised` | `autonomous`) unless a case says otherwise. Exit is always 0, with two exceptions: `guard-review-brief`
blocks with exit 2 + stderr, and `lint` too.
- **BLOCK**: stdout JSON `{"hookSpecificOutput": {"permissionDecision": "deny", "permissionDecisionReason": …}}`.
- **WARN**: stdout JSON `{"hookSpecificOutput": {"additionalContext": …}}` (no `permissionDecision`).
- **ALLOW**: empty stdout.

Payloads (Claude Code shape):
- Bash: `{"tool_name":"Bash","tool_input":{"command":C},"cwd":R,"session_id":S}`, plus `"agent_type":"implementer"`
  for a role.
- Edit: `{"tool_name":"Write","tool_input":{"file_path":ABS,"content":"x"},"cwd":R,"session_id":S}`.
- Prompt: `{"hook_event_name":"UserPromptSubmit","prompt":P,"session_id":S,"cwd":R,"transcript_path":""}`.
- SessionStart: `{"hook_event_name":"SessionStart","session_id":S,"cwd":R,"source":"startup"}` fed to
  `profile.py`. This is what takes the session snapshot (profile + harness.json).
- Browser: `{"tool_name":"mcp__claude-in-chrome__javascript_tool","tool_input":{"action":"javascript_exec","text":JS,"tabId":1},…}`,
  and `mcp__claude-in-chrome__browser_batch` with `{"actions":[{"name":"javascript_tool","input":{…}}]}`.

Use a fresh session id per scenario, so per-session markers in the temp dir do not leak between cases.

## New hook: `approvals.py` (UserPromptSubmit)
- **Attended**: `CLAUDE_CODE_SESSION_ATTENDED != "0"` and `CLAUDE_CODE_ENTRYPOINT` does not start with `sdk-`
  (unset counts as attended).
- **Ledger**: `$(git -C R rev-parse --path-format=absolute --git-common-dir)/harness/approvals.jsonl`, one JSON object
  per line, with keys:
  - `kind`: `plan` | `delegation` | `statement`
  - `ts`: ISO-8601 UTC, e.g. `2026-12-21T22:00:00Z`
  - `session`
  - `change`: the text of `.epe/active` (plan only)
  - `sha256` (plan only)
  - `skill`: `epe-autopilot` | `epe-orchestrator` (delegation only)
  - `text`: the first 500 characters of the prompt (statement only)
- **`plan`**: written when the prompt contains «plan approved» or «plan aprobado» (case-insensitive), `.epe/active`
  exists and its plan file exists (`harness.json → plan_file`, default `plan.md`). `sha256` is the hex sha256 of the
  plan's lines, joined with `\n`, after dropping every line whose stripped text starts with `Status:` or `Approved`.
- **`delegation`**: written when the stripped prompt starts with `/epe-autopilot` or `/epe-orchestrator`.
- **`statement`**: written when the prompt matches `\b(mvp|accept\w*|acept\w*|approv\w*|aprob\w*)\b`
  (case-insensitive). It may coexist with `plan` for the same prompt.
- Nothing is written when the session is not attended. The hook writes nothing to stdout except an optional
  `additionalContext`. A test may append crafted lines to the ledger (for example an old `ts`) to set up a case.

## `gate-plan.py` (Edit/Write on `code`)
It passes only when all of these hold:
1. `.epe/active` holds a relative path under `<changes_dir>/` or `openspec/changes/`, with no `..` segment.
2. The plan file exists under that path.
3. The plan has the line `Status: APPROVED`.
4. Either a `plan` ledger line has the plan's current normalized `sha256`, or a `delegation` line is younger than 12 h.

Messages: a missing approval says `plan approved`. A path rule says `.epe/active`. A missing folder says
`does not exist` and names `<changes_dir>/_archive/<x>` or `openspec/changes/archive/<x>` when such a folder ends in the
same slug. In a project (`R/.agents/harness-manifest.json` exists, shape `{"files": {"<rel>": {"sha256": …, "src": …}}}`),
an Edit/Write on a listed `<rel>` BLOCKs (supervised) or WARNs (autonomous), whether or not it is `code`, and the
message contains `meta-improvements`. A `harness.json` that does not parse, with no snapshot: an edit on any path
outside `exempt` and the harness layer BLOCKs with `harness.json does not parse`.

## Session snapshot (all hooks)
After `profile.py` ran SessionStart for session S, the hooks of S:
- Use the profile read at that moment, even if `.claude/profile.env` changes later. When the file now says something
  else, a BLOCK message contains `next session`.
- Use `harness.json` merged with its snapshot: the union for `code`, `tests`, `test_config`, `protected_branches` and
  `blocked_commands`; the intersection for `exempt`. If the file stops parsing, they use the snapshot alone.
- Without a snapshot for S, they behave as before (they read the files).

`HARNESS_PROFILE` in the environment still wins over both.

## Loud failure
With `HARNESS_FAULT=<hook name without .py>` in the environment, that PreToolUse guard raises inside its body. The
output is a WARN whose text contains `crashed` and `NOT checked`, with exit 0. Applies to: `gate-plan`,
`guard-commands`, `guard-tests`, `guard-browser`.

## `guard-commands.py`
- BLOCK in **both** profiles: writes to `.claude/profile.env`, `.claude/settings.json`, `.claude/settings.local.json` or
  the ledger path (`>`, `>>`, `tee`, `cp`/`mv` with it as target, `sed -i`, and `python3 -c` / `node -e` / `perl -e`
  whose code names it), and `make profile`. Reading them (`cat`, `grep`) passes.
- Everything else in AC11–AC13 and AC15–AC17 follows the profile: BLOCK under supervised, WARN under autonomous.
- `blocked_commands` entries may be strings (a regex, reason `blocked by harness.json`) or `{pattern, reason}`.
- Fixture for branch- and tracking-dependent cases: a git repo with a commit on `main` holding `src/a.py` and
  `tests/test_a.py`, a branch `feat/x`, an untracked `node_modules/x.js`, and `harness.json` with `code: ["src/"]`,
  `tests: ["tests/"]`.

## `guard-tests.py`
`harness.json → test_config` (a list of paths or globs) counts as test paths for the implementer and tester rules.

## `guard-browser.py`
The JavaScript is BLOCKed (both profiles) when it holds `http://` or `https://` to a host outside localhost, 127.0.0.1,
[::1], `*.localhost`, `*.test` and `browser_hosts`, or assigns `location` / calls `window.open` with such a URL. The
settings matcher for `guard-browser` includes `mcp__claude-in-chrome__javascript_tool`.

## `scripts/tdd-check.py`
`python3 R/scripts/tdd-check.py --root R --since REF [--tests P …] [--tasks FILE] [--evidence FILE]`. Exit 0 passes,
exit 1 fails, as today. `--evidence` defaults to `<.epe/active>/evidence.md`. `test_config` paths are diffed with the
tests. A test commit is one whose subject starts with `test`. An implementation commit is any other commit touching
`code`.

## Git hook `pre-commit`
`bash R/scripts/install-hooks.sh` (cwd R) installs `$(git rev-parse --git-path hooks)/pre-commit`. When the commit
stages `code` paths and gate-plan's rule (approved plan + ledger) does not hold:
- `HARNESS_PROFILE=supervised`: `git commit` exits non-zero.
- `HARNESS_PROFILE=autonomous`: the commit succeeds with a warning on stderr.

With no `code` staged it is silent. The hook needs `R/.claude/hooks` and `R/scripts` (copy them into the fixture).

## `scripts/harness-gates.py`
`python3 R/scripts/harness-gates.py --root R --base REF [--branch NAME]`. `--branch` defaults to `$GITHUB_HEAD_REF`,
then the current branch. Exit 0 or 1, one line per gate.
- It fails when `git diff --name-only REF...HEAD` touches a manifest-listed file and the branch does not start with
  `improve/`.
- For each change folder the diff touches that has a `tasks.md`, it runs `tdd-check` (with `--tasks` and
  `--since REF`). It runs `validation-check` when that folder has a `validation.md`.

`R/.github/workflows/harness-gates.yml` exists and runs `make doctor` and `scripts/harness-gates.py`.

## `scripts/doctor.sh`
- Exit 1 when a `blocked_commands` entry does not compile; the output names it.
- Exit 1 when `harness.json` does not parse.
- Warns (no exit change) when `.epe/active` names a folder that does not exist.
- Ruleset check: the gh binary is `$HARNESS_GH`, default `gh`. When `$HARNESS_GH api repos/{owner}/{repo}/branches/<default>/protection`
  fails with 404 **and** `… /rulesets` returns `[]`, it warns with a line containing `gh api`. When the binary is
  missing or the call errors otherwise, the line contains `could not check`.
- Section `IDE guards`: one line per configured IDE file, naming the hooks it runs.

## `.cursor/hooks/session-start.py`
Its output contains `no pre-edit gate`.

## `make closed` / `_memory.render_closed`
- `make closed`: one line per entry with date, state, title and path. `make closed FULL=1` gives today's document.
- `BASE=<ref>` (default `origin/main`, then `main`): entries added or modified on HEAD against it get
  `new in this branch: not binding for this review`.
- `guard-review-brief` lets a review prompt through when it contains either output.

## `track.py` / `branch-flow.py promote`
With `CLAUDECODE=1` in the environment, `set --to quality --approved-by N` and `promote --to main --accepted-by N`
exit non-zero unless the ledger has a `statement` younger than 24 h whose `text` contains N (case-insensitive), and,
respectively, `mvp` or `accept|acept`. Without `CLAUDECODE` they behave as today.

## `orchestrate.sh deny R`
String `blocked_commands` entries come out as globs, the same as object entries.

## Release (AC26)
`VERSION` and `harness.json → harness_version` are 0.6.0. Also required:
- `changelog.d/*auditoria-adversaria.md`
- `memory/meta-improvements/*auditoria-adversaria.md` with `status: applied`
- CLAUDE.md's hook table lists `approvals.py`
- the c22 verdict file no longer says `state: deferred`
- the public-clean lines as in C-25's `check.sh`
