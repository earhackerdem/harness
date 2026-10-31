- 2026-10-31 · 0.4.5 · **A memory entry with a broken frontmatter is caught when it is written** (asked by Saúl Pérez in
  odoo-harness, where a PR found two inbox notes without frontmatter only at merge time and `main` kept five more: no frontmatter,
  `status: pendiente`, `state:` in an inbox note). `lint.py` refuses the edit with the fix (the block to paste, the allowed values,
  the key that folder uses), and `check-journal.py` blocks the close once for an entry the branch or the tree touched, read from git,
  so what the shell wrote is caught too; one already broken on the base does not count. Same rules as doctor and memory-check
  (`_memory.entry_problems`). Check: `changes/C-16-memory-format-hook/check.sh` (12 wrong on 0.4.4, 38/38 after, review included).
