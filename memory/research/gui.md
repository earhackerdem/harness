## A graphical interface for the harness: what the market already has <a id="gui"></a>
- **Question (Saúl, 2026-10-08):** a UI to see the tasks being executed, maybe let a non-dev use the harness; Jira
  only makes sense for an outsider's visibility. Research first.
- **Backlog.md** (MrLesk, MIT; README read 2026-10-08) · **[VERIFIED]**: *"every task is a plain `.md` file in your
  repo"*; `backlog browser` serves a local kanban (drag and drop, forms, *"interactive acceptance criteria editor"*,
  real-time updates, changes sync back to the markdown; listens on 127.0.0.1 only); per-task acceptance criteria and a
  project-wide Definition of Done added to every task; MCP server (`backlog mcp start`) with workflow resources for
  agents. Closest model to this harness: the repo is the source of truth, the UI is a renderer.
- **Vibe Kanban** (BloopAI, Apache-2.0; README read 2026-10-08) · **[VERIFIED]**: kanban that *runs* agents (10+:
  Claude Code, Codex, Gemini CLI, Copilot…), one workspace per task with its own branch, terminal and dev server; review
  diffs with inline comments, preview, open PRs. Tasks in its own local DB, not in the repo. README opens with
  *"Vibe Kanban is sunsetting."* A market signal: UI-over-agents products churn.
- **Conductor** (conductor.build; site and third-party guides) · **[VERIFIED on their site]**: Mac app running several
  Claude Code sessions, one worktree/branch per workspace, diffs, checks, PR path. Visual layer over what
  `claude --worktree` already does.
- **Hook-fed observability dashboards** (disler/claude-code-hooks-multi-agent-observability, simple10/agents-observe,
  hoangsonww, zpankz skill; listings read 2026-10-08) · **[third-party listings]**: all the same shape: hook scripts
  POST every PreToolUse/PostToolUse/SubagentStop event to a small server (SQLite or JSONL) that streams to a web client
  (Vue/React) with session replay and parent/subagent lanes. None reads a task model; they show tool calls.
- **Claude Code cloud sessions** (code.claude.com/docs/en/claude-code-on-the-web, read 2026-10-08) · **[VERIFIED]**:
  browser (claude.ai/code), mobile, desktop; the VM clones the GitHub repo; *"Subagents defined in your repo's
  `.claude/agents/` are picked up automatically"*; settings come from the repo's `.claude/settings.json` (so the
  harness's hooks run there); diff view with inline comments, PR creation, **session sharing** (Team visibility on
  Team/Enterprise, Public on Pro/Max; *"recipients see the latest state when they open the link"*). Pro/Max/Team plans.
  This is the official "no terminal" surface: a non-dev can start, watch and steer a session on a harness repo without
  anything built here.
- **Reading:** three different products hide under "a UI for the harness": (1) a **viewer** of the work (what Backlog.md
  renders from markdown); (2) a **live monitor** of agents (the hook dashboards); (3) a **runtime** a non-dev drives
  (Vibe Kanban, Conductor, claude.ai/code). The harness's state is already files in the repo (`changes/*/`, `tasks.md`,
  `.epe/active`, journal), so (1) is a renderer with zero new state; (2) is one hook plus a JSONL; (3) is a product
  and the market already ships it, with casualties.
