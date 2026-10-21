---
date: 2026-10-08
status: open
---

Restructure into core + flavor packs (`flavors/development/`, `flavors/content/`: templates, flavor skills, agents, EPE extensions; shared skills stop carrying "in the content flavor…" branches; `mixed` disappears). Measured 2026-10-08: >90% of the repo is flavor-neutral (183 content + 174 development template lines + 32-line `produce-content` + 2 conditional lines). Saúl asked whether one harness for both is too ambitious; proposed as the alternative to two repos (D7's duplication)

**Why it matters:** lets each flavor grow without the other becoming a tail of exceptions; decides how the README pitches the harness

**Status:** open
