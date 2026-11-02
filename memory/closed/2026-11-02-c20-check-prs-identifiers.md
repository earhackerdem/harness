---
date: 2026-11-02
state: frozen
anchor: journal: 2026-11-02 · C-20 branch flow dev → staging → main
---
C-20 review (opinion): the new code in `scripts/check-prs.py` names its variables in Spanish (`graves`, `avisos`, `notas`, `detras`), against D9 (the harness is written in English)

**Verdict and why:** rejected. The file was written that way before C-20 and the new function reads like the code around it;
translating only the new lines would leave one file in two languages. Translating the whole file is its own trivial change.
