# Validation — C-06-claude-imports-agents

For: Saúl Pérez (author).

## What changes, in one sentence
Claude Code now loads `AGENTS.md` at every start through an import in `CLAUDE.md`, instead of being asked to read it.

## Check steps
1. Open `CLAUDE.md`: its first content line is `@AGENTS.md`.
- [ ] Seen.
2. Start a new Claude Code session in this repo and run `/context`.
- [ ] `AGENTS.md` appears under Memory files together with `CLAUDE.md`.
3. In a repo adopted with its own `AGENTS.md`/`CLAUDE.md` (`make adopt`), open both files.
- [ ] The appended blocks contain `@docs/harness/AGENTS.md` and `@AGENTS.md` respectively.

## What it does NOT do
- It does not change what Cursor, Copilot or Antigravity read: they keep reading `AGENTS.md` directly.
