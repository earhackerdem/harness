---
date: 2026-10-19
status: open
---

`journal_globs` (or honour sub-repo journals): `check-journal` only recognises `memory/journal/`; a project whose work lands in vendored sub-repos with their own journal (`sh_repos/*/memoria/bitacora/` in an Odoo project generated from this template) gets one spurious nag per session

**Why it matters:** a nag that is wrong once a session teaches people to ignore the hook

**Status:** open
