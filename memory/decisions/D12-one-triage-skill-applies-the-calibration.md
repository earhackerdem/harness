---
id: D12
date: 2026-10-08
status: accepted
---

## D12 — One `/triage` skill applies the calibration ladder; it suggests itself only without an active change
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez (author) ("procede")
- **Decision:** a single skill, `triage`, reads one request and answers in one message: rung (nothing · change · brief ·
  PRD · codebase-context, or a route to review/memory/retro), reason with the signal seen, next command, execution hint
  (development). It does no work and writes no files; the verdict is recorded by `/epe-0-new` in the story's `Triage:`
  line. The `skill-nudge` hook gains `only_without_active` so the hint fires on new-work prompts only when `.epe/active`
  is absent. Lower rung wins; "nothing" is legitimate.
- **Why:** the ladder in `AGENTS.md` depended on the agent remembering it at the one moment it tends to be skipped (a
  new request, no change open). Saúl asked for skills that evaluate the request; one skill instead of two because "go
  straight to EPE?" and "needs a PRD?" are rungs of the same ladder and two readings can disagree.
- **Discarded:** two skills; a blocking gate (would fire on every question; the gate stays `gate-plan`).
- **Change:** `changes/C-03-triage/`.
