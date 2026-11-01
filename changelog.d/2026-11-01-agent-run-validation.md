- 2026-11-01 · 0.4.7 · **The agent runs `validation.md` before the human, and tries to break each criterion** (asked by Saúl
  Pérez: what came from GlobalHealth was a free pass, with no case run one by one, no setup and no minimum of edge cases).
  `validation.md` gets a `## Setup` block (the project's commands, `Ready when:`, `Run:`) and, per criterion, a cases table next to
  the human's box: one happy case and six categories (boundary, invalid, zero-many, interruption, permission, dependency), each a
  case or a one-line reason. `make validation-check` (`scripts/validation-check.py`, stdlib only) refuses the hand-over while a
  story criterion lacks its cases, a category is unaccounted, a case has no `PASS`/`FIXED`/`ESCALATED` with an evidence file that
  reaches the PR, a committed case vanished, or an `Expected` changed after it was committed; `STAGE=cases` runs before the code.
  Hooked in epe-3-execute, epe-5-apply, epe-autopilot, epe-6-archive, the review's DoD, the OpenSpec rules and the PR template;
  method in `docs/validation.md`, sources in `memory/research/edge-cases.md`. From the method's first real run (odoo-harness
  PR #37: 4 real defects, 2 seen only in screenshots), `## Setup` also requires `Fixture:` and `Masking:`, the template asks
  for a `Data:` glossary and exact expecteds (the gate warns on one with no datum), and the agent smoke-runs its own script
  first. Check: `changes/C-18-agent-run-validation/check.sh` (65 wrong on 0.4.5, 144/144 after, review included).
