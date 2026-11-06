---
date: 2026-11-06
status: applied
---

From Saúl Pérez: ODD as a lighter path for fixes, measured against the full cycle, and the rung that follows (C-25, 0.5.4)

**Why:** he read that ODD (Organic Driven Development, gentle-ai v3) suits fixes where the ceremony is too much, and asked to test it on a
small addon against the current cycle. Four runs per arm: both fixed the defect correctly; the light flow cost 40 % less, and
missed, 4 of 4 times, the stale stored rows that the full cycle flagged 4 of 4 times. The rung keeps the question and drops the folder.

**Where it lives:** 0.5.4, C-25 (`changes/C-25-peldano-fix/`): `.agents/skills/triage/SKILL.md` (rung and recipe), `AGENTS.md` (table row),
`memory/research/odd-vs-epe-fix.md`. Projects get it with `make harness-update`.

**Left open, on purpose:** `gate-plan` still blocks a fix with no approved plan under `supervised` (a plan marked as a fix would let it
through); `verde-real` accepts «0 of 0 tests»; `just cambio` needs a remote. Each deserves its own entry if Saúl wants it.
