---
id: D15
date: 2026-10-08
status: accepted
---

## D15 — `AGENTS.md` is the single source; `CLAUDE.md` imports it with `@AGENTS.md`
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez (author) ("ok sigamos tu recomendación")
- **Decision:** `CLAUDE.md` starts with `@AGENTS.md` and keeps only what is specific to Claude Code. In adopt mode the
  appended blocks carry the same chain: `CLAUDE.md` → `@AGENTS.md` → `@docs/harness/AGENTS.md`. Not a symlink, not the
  reverse, not deleting `CLAUDE.md`.
- **Why (verified 2026-10-08, code.claude.com/docs/en/memory):** Claude Code reads `AGENTS.md` natively only from
  v2.1.277 and only when no `CLAUDE.md`, `.claude/CLAUDE.md` or `CLAUDE.local.md` exists in the directory or above; with a
  `CLAUDE.md` present it reads only that file, and a `CLAUDE.md` that imports `AGENTS.md` loads both. Our previous
  `CLAUDE.md` said "read AGENTS.md first" in prose, so the single source was loaded only if Claude chose to. The other
  IDEs read `AGENTS.md` directly; a vendor-named file as the source would make them read a symlink.
- **Discarded:** symlink `CLAUDE.md → AGENTS.md` (equivalent for Claude, moves the Claude-only notes to `.claude/rules/`,
  needs symlinks on Windows); deleting `CLAUDE.md` (silent failure on older versions and with any `CLAUDE.local.md`).
- **Change:** `changes/C-06-claude-imports-agents/`.
