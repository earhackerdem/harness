---
date: 2026-10-31
status: applied
---

From odoo-harness (Saúl Pérez): a memory entry with a broken frontmatter is refused when written and at the close, not at merge

**Why:** another session's PR in odoo-harness found two inbox notes without frontmatter only through `make memory-check` at merge
time, and `main` carried five more (no frontmatter, a Spanish status, `state:` in an inbox note) that `doctor` listed as ⚠️ and
nobody read. Saúl Pérez: «revisa si eso se puede solucionar con un hook». The rules existed; the gate at write time did not.

**Where it lives:** 0.4.5, C-16 (`changes/C-16-memory-format-hook/`), `.claude/hooks/_memory.py` (`entry_problems`, the single
source `problems` now uses), `lint.py` (after each edit), `check-journal.py` (at the close, from git), CLAUDE.md, docs/memory.md,
the memory README and its seed. No new hook registration: both were already wired in Claude Code and VS Code.
