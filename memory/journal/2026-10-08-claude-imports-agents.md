# 2026-10-08 — `CLAUDE.md` imports `AGENTS.md` (C-06)

**Who:** Saúl Pérez (author) with Claude.

## Intent
Saúl asked whether `AGENTS.md` should be the single source with `CLAUDE.md` as a symlink, or the reverse. Checked the
official memory docs: with a `CLAUDE.md` present Claude reads only it; an `@AGENTS.md` import loads both; native
`AGENTS.md` reading is version-gated and disabled by any `CLAUDE.local.md`. Recommended the import; Saúl agreed.

## What was done
- `CLAUDE.md` now starts with `@AGENTS.md`; the prose "read it first" was the defect (loaded only if Claude chose to).
- `adopt.sh`: the appended `AGENTS.md` block ends with `@docs/harness/AGENTS.md`, the appended `CLAUDE.md` block starts
  with `@AGENTS.md`. `docs/ides.md` row updated. D15. Synced to the content projects.

## Verification
Adopt on a scratch repo with its own `AGENTS.md` and `CLAUDE.md`: both imports present, chain target exists; fresh
adopt copies the new head. doctor + skills-check green ×3.

## Declared debt
- Not observed live that `/context` lists `AGENTS.md` under Memory files after this change: do it in the next session
  (`/context` is the documented check).
