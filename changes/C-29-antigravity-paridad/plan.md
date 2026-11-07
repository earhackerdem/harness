# Plan — C-29-antigravity-paridad

Status: APPROVED
Approved: 2026-11-07, by Saúl Pérez (author): «puedes hacer los cambios» with the improvement going upstream and back through `make harness-update`, under the standing authorization to take harness improvements first (push and PR; he merges).

## Goal
Antigravity runs the harness hooks and agents through one adapter that reads `.claude/settings.json`; 0.5.8.

## What gets touched
`.claude/hooks/antigravity.py` (new), `scripts/antigravity-sync.py` (new), `.agents/hooks.json` and `.agents/agents/*` (generated), `Makefile` (`antigravity` recipe), `docs/ides.md`, `memory/research/antigravity-hooks-medido.md`, release files, this folder.

## What does NOT get touched
The existing hooks and `_harness.py`: the adapter feeds them the Claude payload, so a project's own hooks (Odoo's) come along without a copy. `.claude/settings.json`, Cursor and VS Code files. No MCP config: nothing in the harness calls it from Antigravity (the browser pass uses Playwright over the shell).

## Decisions affected
None in `memory/decisions/`; no `memory/closed/` verdict on this. It does reverse a line of `docs/ides.md` («Antigravity: hooks none, agents no»), measured wrong.

## Tests: one per criterion (`check.sh`)
Payloads as `agy` 1.5.2 sends them (recorded 2026-11-07), run the way Antigravity runs them: cwd `<root>/.agents`, relative command, in a throwaway git repo that carries the hooks. Red against 0.5.7 (the files do not exist). The live run inside the IDE is manual and lands in `evidence.md`.

## Tickets
1. measure (done, the research note); 2. story, plan, check.sh red; 3. adapter, generator, recipe; 4. docs, release; 5. `make checks`, live smoke with `agy`, evidence; 6. PR.

## Debt (recorded, not done here)
`PostToolUse` output reaches the model one call late. `stamp.py` provenance is `unknown` in Antigravity. `guard-browser` has no equivalent. Subagent in an isolated worktree and a project `mcp_config.json` not measured. The IDE (not the CLI) is the last gate.
