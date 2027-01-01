# CLAUDE.md

@AGENTS.md

The line above imports the repo rules from **AGENTS.md**, the single source shared with Cursor, Copilot, Codex and
Antigravity: Claude Code loads them with this file at every start (an `@` import, not a reminder to go read them).
Keep it first. This file only adds what is specific to Claude Code.

## What can't be hooked
The **skeptical partner** principle (AGENTS.md) is enforced by no hook: it depends on you. Before executing anything
substantive, name the assumption, verify it and offer an alternative. It's the rule most easily forgotten in a hurry.

## Active hooks (`.claude/settings.json`)
| Event | Hook | What it does |
|---|---|---|
| SessionStart | `profile.py` | who you work with and their PROFILE (supervised blocks / autonomous warns); the project's lane (`harness.json → track`): what it defers and the MVP gate; takes the session snapshot: the profile is frozen for the session and `harness.json` can only get stricter until the next one (C-35) |
| SessionStart | `session-guard.py` | branch, live/zombie worktrees, dirty tree from someone else (snapshot for `guard-git-add`) |
| SessionStart | `inbox.py` | up to 3 open items from `memory/inbox/` |
| SessionStart | `memory-compaction.py notify` | unswept compactions (`/epe-memory`); from 3 compactions in THIS session (by `session_id`), a line asking you to tell the person `/epe-memory` then `/clear` at the end of the step |
| UserPromptSubmit | `approvals.py` | the person's own words, in `<git common dir>/harness/approvals.jsonl` (local, never committed): «plan approved» with the plan's hash, `/epe-autopilot` · `/epe-orchestrator` as a 12 h delegation, «apruebo el mock <slug>» and «sin mock» (C-36), statements naming an approver; only in an attended session (`claude -p` records nothing) (C-35) |
| UserPromptSubmit | `skill-nudge.py` | suggests the skill for the topic (`harness.json` → `skill_hints`), once per session |
| PreToolUse Bash | `guard-commands.py` | push to protected branches, force, `gh pr merge`, a `git merge`/`pull` that would merge onto a protected or stage branch (main into your own branch passes), reset --hard, rm -rf, plus `blocked_commands` (strings or `{pattern, reason}`); since C-35 also a bare `git push` (or `--all`) on a protected branch, `--no-verify` and `core.hooksPath`, git aliases for push/merge/reset, GraphQL and curl merges, the same inside `python -c` / `node -e` / `sh -c` / `eval`, and `rm -rf` · `git clean` · `git restore` · `stash drop` when they would destroy tracked or uncommitted work; quoted text is data (a grep for «git push --force» passes); in both profiles, work left running past the command (`&` not waited for, `nohup`, `disown`, `setsid`) without `run_in_background`, and any write to `profile.env`, the Claude settings, the approvals ledger or the session snapshot; in both profiles, a kill nobody identified: `pkill`, `killall`, `fuser -k`, `kill -1`/`0`, `kill` fed by pgrep/lsof/ps or xargs (`kill <PID>` passes; it does not see inside a script, a heredoc or pipe into a shell, a container or `ssh`) |
| PreToolUse Bash | `guard-git-add.py` | blocks `git add -A`/`commit -a` if you started with someone else's changes |
| PreToolUse Edit/Write | `gate-plan.py` | editing `code` requires `.epe/active` (inside the changes folder) + a plan with `Status: APPROVED` **whose hash the person approved in the ledger** (or a delegation younger than 12 h); in a project, harness-owned files (the manifest) are not edited in place; the ledger itself is never edited by a tool |
| PreToolUse Edit/Write | `gate-plan.py`, mock gate | with `harness.json → mock`, first and in **both** profiles: until the person approves the mock of the active change (`Screens:` in the plan), only `mock.paths` is edited; same rule in `pre-commit`. Without an active change it does not apply (C-36) |
| PreToolUse Bash · Edit/Write | `guard-commands.py`, `gate-plan.py`, database stage | with `harness.json → database` in `persistent`, in **both** profiles: no rewriting a migration already on a protected branch, no `alembic downgrade` · `compose down -v` · `dropdb` · `migrate:fresh` and the like; same migration rule in `pre-commit`, which also refuses an agent's commit that relaxes the declaration (C-37) |
| PreToolUse Edit/Write | `guard-tests.py` | inside a `tester` subagent, only `tests` paths; inside an `implementer`, never `tests`; inside `browser-runner`, only a change's `validation/` folder (role = `agent_type`, or `HARNESS_ROLE`) |
| PreToolUse Agent | `guard-review-brief.py` | an adversarial-review subagent must carry the closed index (`make closed`) in its prompt |
| PreToolUse Chrome | `guard-browser.py` | the browser tools are allowed without a prompt (exploratory pass), and navigation is fenced to local files (`file://`), localhost, `*.localhost`, `*.test` and `harness.json → browser_hosts`; blocks in both profiles |
| PostToolUse Edit/Write | `lint.py` | py_compile (with the project's Python: `harness.json → python`, else the nearest `.venv`) · json · xml · bash -n · node --check (.js/.mjs, silent without node) over `code` and the agentic layer; a memory entry's frontmatter after each edit (C-16) |
| Stop | `check-journal.py` | if you wrote work but no journal entry, blocks the close once; at the close, also for a memory entry the branch touched with a broken frontmatter, written by any tool, once per set of problems (C-16); and once per session and branch if the branch has commits only on this machine, or is pushed with no PR (C-40) |
| PreCompact | `memory-compaction.py mark` | leaves the breadcrumb to sweep later |
| SessionStart · UserPromptSubmit · PreToolUse Bash | `stamp.py` | writes `<git dir>/harness-stamp.json` with the model, effort, Claude Code version and entrypoint read from the session transcript (not self-reported); `stamp.py flow <name>` declares the flow. The git `commit-msg` hook (`make install-hooks`) turns it into trailers; `make provenance` reads them (C-26) |

The same hooks run in VS Code (`.github/hooks/`) and, those with an event, in Cursor (`.cursor/hooks.json`);
`_harness.py` adapts the format (docs/ides.md). On any error, hooks exit 0: they never break the flow, but a
guard that crashes says so (`<hook> crashed (…): this call was NOT checked`) instead of letting the call through in
silence (C-35).
Documented escapes: `NO-CLOSED: <reason>` in the prompt of a subagent that isn't a review one.

## Known limit of the edit hooks
`gate-plan`, `lint` and `check-journal` see the Edit/Write tools. **What gets written through Bash (`cat`, `sed`,
heredoc) they don't see**, and in bypass mode the agent tends to write that way (measured at origin: 10 writes, 0
warnings). This isn't fixed by parsing the command (every unforeseen form would be a false negative): it's declared,
and in those sessions the rule depends on you again. The exception is memory: the close reads git, not the tools, so a
broken entry written by the shell is still caught at the close. If you're starting with this repo, start in the default mode or
`acceptEdits`.

Since C-35 the net for what the shell writes is git, not parsing: the `pre-commit` hook (`make install-hooks`) refuses
a commit that stages `code` without an approved plan, and `.github/workflows/harness-gates.yml` re-runs `tdd-check`,
`validation-check` and the harness-owned-files rule on every PR. `guard-commands` reads quote-aware words and the inline
code of interpreters, so the common evasions (`python -c`, `$g push`, aliases, GraphQL merges) stop, but the shell is
open-ended: what still passes is the same class as the declared limits in `memory/closed/`, and a determined agent can
forge the ledger through the shell. That is a deliberate forgery the transcript shows, not a line in a plan. The
server is the last word: `make doctor` warns while the default branch has no ruleset and prints the command to add one.

## Private memory vs repo memory
Your private memory (`~/.claude/projects/<slug>/memory/`) keeps how to work with this repo and this person.
Everything another person or session needs to read goes to the repo's `memory/`. When in doubt, the repo.
`/epe-memory` sweeps both.

## Agents
`cold-reader` (one section, no context: where it stumbles) and `dod-checker` (checklist against artifact). Their
results are hypotheses the writer verifies, never the close. `tester` and `implementer` execute one development task
each side of the barrier (`/epe-3-execute`); you re-run red and green yourself and you commit, they don't.
`browser-runner` (`model: haiku`, `effort: low`) only runs browser or Playwright steps already written and reports what it saw; you look at
every screenshot and write the result. The optional model profile for this machine, model **and effort**: `make model-profile`
(docs/models.md); `ORCH_EFFORT` sets a headless child's.
