---
date: 2026-11-06
status: applied
---

From Saúl Pérez: the update recipe should leave its own flow in the provenance trailers (C-28, 0.5.7)

**Why:** after C-26 the first two `harness-update` PRs of a derived project carried `Flow: unknown`: nobody declares a flow in an update, and the
point of the trailers is that a reader can tell an update from unlabelled work. Declared by the updater itself, not by a note in a skill, because a
step that depends on being remembered is the one that gets skipped.

**Where it lives:** 0.5.7, C-28 (`changes/C-28-flujo-harness-update/`): `scripts/harness-sync.py`, `docs/updating.md`. Projects get it with `make harness-update`.

**Left open, on purpose:** the updater's «conflict» state never clears after a hand merge (the manifest keeps the old upstream hash); a
`--resolved <file>` would fix it. Noted in the plan's Debt and in the project's inbox.
