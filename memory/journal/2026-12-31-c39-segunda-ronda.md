---
date: 2026-12-31
---
# C-39: second round applied

Since the first entry: independent review (two rounds) and a trim on Earvin Saúl Pérez Ramos's word. Saúl Pérez then
approved five round-2 findings; applied, with red cases first. The worst was a regression of the trim: `sudo -uroot`
hid the command from every rule. Lesson: a change to `_strip` touches every rule; compare verdicts against main.
Those five fixes have no independent review. Two findings deferred (memory/closed/). Merge is Saúl's.
