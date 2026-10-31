# 2026-10-31 · C-16 memory format checked when written

Saúl Pérez (architect), from odoo-harness: another session's PR fixed two inbox notes without frontmatter at merge time, and
`main` still had five broken entries; he asked whether a hook could solve it. Claude (Opus 5.5) moved the per-entry rules of
`_memory.problems` into `entry_problems` (with the fix in each message), called it from `lint.py` after each edit of a memory
entry and from `check-journal.py` at the close over what git says the branch and the tree touched (so shell writes count and
legacy entries on the base don't). Check 12 wrong → 23/23, then one review round (6 findings: 5 applied with their red first, among them non-ASCII names
unseen at the close and a second broken entry in the same session; 1 deferred to closed/) → 38/38; on the real case `lint.py` refuses each of odoo-harness's five
entries with its fix. Version 0.4.5. Not covered: a client repo's own `memoria/` (another layout, out of scope).
