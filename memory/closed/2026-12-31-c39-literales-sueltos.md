---
date: 2026-12-31
state: deferred
anchor: journal: 2026-12-31 · C-39 second round
---
C-39 review: stray string literals in `python -c` / `node -e` are read as a command and can block it

**Verdict and why:** deferred. Low severity; errs on the side of blocking. Telling data from a command there needs a real parser. Earvin Saúl Pérez Ramos approved applying the other five and left this one out.
