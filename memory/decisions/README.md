# Harness decisions (lightweight ADR)

States: Accepted · Revised · Proposed · Discarded. Nothing is deleted; when something changes it is marked Revised with
a date and linked to the new one. Order: from most structural to most tactical.

## Writing an entry
One file per decision, `memory/decisions/D<n>-slug.md`. `make decision-next` prints the next free id; if two
branches took the same one, `make memory-check` says so after the merge and the later one is renumbered.

```
---
id: D2
date: 2026-10-20
status: accepted
---
## D2 — <Title>
- **Status:** Accepted · 2026-10-20 · decided by: <name (role)>
- **Decision:** …
- **Why:** …
- **Discarded alternatives:** …
```
