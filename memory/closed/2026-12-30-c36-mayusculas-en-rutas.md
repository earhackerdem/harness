---
date: 2026-12-30
state: deferred
anchor: journal: 2026-12-30 · C-38 mock gate review
---
C-36 review: on macOS a path with different case (`Backend/a.py`) skips the plan gate and the mock gate at edit time

**Verdict and why:** deferred. Predates both PRs: `is_code`/`matches` compare case-sensitively. git keeps the original case, so pre-commit still judges the commit (not run). Its own change. Decided by the applying agent; to be confirmed by Earvin Saúl Pérez Ramos.
