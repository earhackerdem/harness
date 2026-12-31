---
date: 2026-12-30
status: applied
---

From Saúl Pérez, in GlobalHealth: the agent followed `/epe-2-plan`, produced a loose HTML and was about to program; «priorizemos el harness»

**Why:** `docs/mock-in-app.md` (0.5.13) described the mock in the app, but no skill pointed at it and no gate could tell the
mock from the product. A rule that gets skipped is fixed with a gate. Saúl Pérez (author), 2026-12-30: it blocks in both
profiles; one stop, where they read the mock and the technical plan; after that only drastic changes stop the agent, since
their role is to bring the client's feedback to the mock.

**Where it lives:** 0.7.0, C-36 (`changes/C-36-mock-antes-de-programar/`).

**Left open:** `stage: pre-release | released` (next story); no active change means no mock gate.
