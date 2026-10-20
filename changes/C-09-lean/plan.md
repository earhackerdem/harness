# Plan — C-09-lean

Status: APPROVED
Date: 2026-10-10 · Approved by: Saúl Pérez (author) on 2026-10-10 ("haz las primeras 2")

## Goal
Same guarantees, fewer turns: subagents only when the ticket is big enough, reading only what the story cites, no re-reading during execution. Measured with the runner.

## Scope / Out of scope
- In: `epe-1-explore` (Phase 0 headings-only, greenfield shortcut), `epe-2-plan` (roles threshold), `epe-3-execute` (read once), plan template legend, `harness.json → roles`, docs (epe-cycle, flavors), D18, runner arm `harness-lean`, 5 measured runs.
- Out: trimming SessionStart hooks (small), removing the product layer from the lab prompt (it is part of the task), the openspec engine measurement (same batch, separate arm).

## Interface contract
`harness.json → roles: "auto" | "always" | "never"` (prose rule read by the plan skill; `tdd-check` unchanged). Runner arm names: `harness-lean`, `openspec-engine`.

## Tickets
| ID | Type | Description | AC | Execution |
|---|---|---|---|---|
| T-01 | configuration | skill edits, template legend, roles key, docs | AC1–AC3 | single |
| T-02 | configuration | runner arms + 5 detached runs each (lean, openspec-engine) | AC4 | single |
| T-03 | configuration | sync + checks ×3; results into research.md | AC5, AC4 | single |

## Test plan
| AC | Test |
|---|---|
| AC1–AC3 | dod-style read of the three skills (text present); skills-check green |
| AC4 | runner: median cost/turns of `harness-lean` vs `harness` (previous 5) and vs `bare`; compliance count |
| AC5 | checks ×3 |

## Gate that closes the work
Runner results recorded; checks green.
