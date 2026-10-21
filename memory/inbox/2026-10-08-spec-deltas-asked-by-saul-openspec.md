---
date: 2026-10-08
status: open
---

Spec deltas (asked by Saúl, OpenSpec model): optional `product/specs/<capability>.md` in OpenSpec's format (Purpose · Requirement · Scenario GIVEN/WHEN/THEN) as the accumulated truth of what the product does; a story's AC become its delta (`## ADDED / MODIFIED / REMOVED Requirements`), folded in by `make epe-archive`. Only when the product layer exists (calibrate). Today applied vs pending is only location (`changes/` vs `_archive/`) plus CHANGELOG; nothing accumulates behaviour per capability

**Why it matters:** without it the AC of shipped changes live only in archived stories; a product with several epics and people re-derives "what does it do now"

**Status:** open
