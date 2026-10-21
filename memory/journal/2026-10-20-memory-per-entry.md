# 2026-10-20 — Memory is one file per entry (C-11, 0.4.0)

**Who:** Saúl Pérez (author), with Claude in GlobalHealth's session, working on the template.

## Intent
GlobalHealth's PR #27 conflicted with PR #26 on `memory/inbox.md` and `memory/research.md`. Saúl Pérez asked whether
this could be solved, since the first version of the harness had the same problem. He chose the root fix
("Lo prefiero de fondo"), in the template first and then brought into the project, with the whole memory in scope
and the changelog from fragments.

## What was done
- `.claude/hooks/_memory.py`, one parser shared by the hooks and the scripts. It reads `memory/<kind>/` with one
  file per entry and still parses the old single files while a project has them.
- `scripts/memory-migrate.py` (`make memory-migrate`, `DRY_RUN=1`). It is lossless by check: one line not found
  and nothing is written.
- Readers on the new layout:
  - the inbox hook and `make inbox`;
  - guard-review-brief;
  - memory-check: duplicate ids, unknown statuses, old files back, CHANGELOG lines written by hand;
  - harness-harvest, doctor, and `make new`/`make adopt`.
- New recipes: `closed`, `changelog`, `decision-next`.
- Writers updated: skills, templates, AGENTS.md, CLAUDE.md, the Cursor rule and docs. docs/memory.md was rewritten.
- The template migrated itself. VERSION is now 0.4.0.

## Verification
`check.sh`: 35/35 on the branch, 32 wrong against 0.3.3. A copy of GlobalHealth migrates with full coverage and a
byte-identical CHANGELOG. Details in `changes/C-11-memory-per-entry/evidence.md`.

## Surprises
- GlobalHealth had 11 open ideas appended as bullets under `## Closed`, which the hook never showed. They include
  the table-name ADR and FR-014. That is the monolith's failure mode itself: appending at the end lands in the
  wrong section.
- A 💤 with a past date under Closed means parked, not "back on". The first parser got it wrong and the copy of
  GlobalHealth exposed it.

## Declared debt
See evidence.md § Debt. Next: bring it into GlobalHealth (`make harness-update`, `make memory-migrate DRY_RUN=1`,
the real run, a PR).
