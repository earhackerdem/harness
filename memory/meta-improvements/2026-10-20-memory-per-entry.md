---
date: 2026-10-20
status: applied
---

From GlobalHealth (Saúl Pérez): memory as one file per entry, not only the journal

**Why:** PR #27 (research) conflicted with PR #26 (a feature) on `memory/inbox.md` and `memory/research.md`, the
same day two branches could both have created `D18`, and every archive appended to `CHANGELOG.md`. The journal
had solved this in the first version of the harness and the rest of `memory/` never followed. Saúl Pérez chose the
root fix ("Lo prefiero de fondo") over `merge=union` (tested: it works for append-append but silently duplicates a
row edited on both sides), with the whole memory in scope and the changelog from fragments.

**Where it lives:** 0.4.0, `changes/C-11-memory-per-entry/`, `.claude/hooks/_memory.py`, `scripts/memory-migrate.py`,
docs/memory.md.
