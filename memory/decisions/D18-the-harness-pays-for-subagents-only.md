---
id: D18
date: 2026-10-10
status: accepted
---

## D18 — The harness pays for subagents only above a size threshold, reads what the story cites, and reads once
- **Status:** Accepted · 2026-10-10 · decided by: Saúl Pérez (author) ("haz las primeras 2")
- **Decision:** `harness.json → roles` (`auto` default): tester/implementer only for tickets with 3+ criteria or 2+
  implementation files; smaller tickets are `single` with the red still committed as `test:` first. Exploration reads
  decision and closed headings and opens only cited entries; greenfield shortcut when `code` is empty. Execution
  reads the plan once. Gate, `test:`-first commits, `tdd-check`, evidence and validation unchanged.
- **Why:** measured: the harness cost 3.3× bare Claude Code for the same first change; after this, 1.7× ($4.4 vs
  $2.6 per run, 5 runs each), compliance kept. The OpenSpec engine with the same cuts: $4.5, 29 scenarios, 31 tests,
  `validate --strict` 5/5.
- **Discarded:** dropping the gate or the red-first discipline (they are the point); removing evidence/validation.
- **Change:** `changes/C-09-lean/`.
