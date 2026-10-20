# Evidence — C-06-claude-imports-agents

Date: 2026-10-08 · Branch: `main` (no commits) · Executed by: Claude for Saúl Pérez (author)

| Check | Result | Verdict |
|---|---|---|
| `sed -n 3p CLAUDE.md` in the three repos | `@AGENTS.md` | ✅ |
| `make adopt` on a scratch repo with own `AGENTS.md` and `CLAUDE.md` | `AGENTS.md` block ends with `@docs/harness/AGENTS.md` (line 10); `CLAUDE.md` block starts with `@AGENTS.md` (line 4); `docs/harness/AGENTS.md` exists | ✅ |
| Fresh `make adopt` (no own files) | copied `CLAUDE.md` starts with `@AGENTS.md` | ✅ |
| `make doctor` + `make skills-check` ×3 | green, 15 skills · 0 errors | ✅ |

Traceability: AC1 → rows 1 and 3 · AC2 → row 2 · AC3 → row 4.

## Declared debt
- The live check (`/context` listing `AGENTS.md` under Memory files) is for the next Claude Code session, not this one.
