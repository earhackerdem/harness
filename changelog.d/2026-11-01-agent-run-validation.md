- 2026-11-01 · 0.4.7 · **The agent runs `validation.md` before the human, and tries to break each criterion** (asked by Saúl
  Pérez: what came from GlobalHealth was a free pass, with no case run one by one, no setup and no minimum of edge cases).
  `validation.md` gets a `## Setup` block (the project's commands, `Ready when:`, `Run:`) and, per criterion, a cases table next to
  the human's box: one happy case and six categories (boundary, invalid, zero-many, interruption, permission, dependency), each a
  case or a one-line reason. `make validation-check` (`scripts/validation-check.py`, stdlib only) refuses the hand-over while a
  story criterion lacks its cases, a category is unaccounted, a case has no `PASS`/`FIXED`/`ESCALATED` with an evidence file that
  reaches the PR, a committed case vanished, or an `Expected` changed after it was committed; `STAGE=cases` runs before the code.
  Hooked in epe-3-execute, epe-5-apply, epe-autopilot, epe-6-archive, the review's DoD, the OpenSpec rules and the PR template;
  method in `docs/validation.md`, sources in `memory/research/edge-cases.md`. Check:
  `changes/C-18-agent-run-validation/check.sh` (65 wrong on 0.4.5, 114/114 after, review included).
