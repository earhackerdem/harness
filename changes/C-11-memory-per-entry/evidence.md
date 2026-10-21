# Evidence — C-11-memory-per-entry

## Red before green
`check.sh <export of origin/main (0.3.3)>`: 32 WRONG of 35, exit 1. The 3 that pass there are vacuous on 0.3.3
(the dry run "writes nothing" because the script does not exist; the guard blocks a finder without the index; doctor
has no memory section to warn about in a fresh project).

## Green
`bash changes/C-11-memory-per-entry/check.sh` on this branch: 35/35 ok, exit 0.

| AC | Cases | Result |
|---|---|---|
| AC1 | two branches add one record of every kind (inbox, closed, research, decision, meta-improvement, changelog fragment): both merges exit 0, 12/12 present | ✅ |
| AC2 | synthetic fixture with a real project's shapes (blank lines inside tables, a different Closed table, Spanish statuses, bullets appended under Closed, `##`/`###` anchors, a placeholder topic, two decision formats): dry run writes nothing, real run passes the coverage check, counts per kind, second run no-op, CHANGELOG byte-identical; the coverage check reports a lost cell and a lost line; this template's real monoliths at 1b36fdf: 36 inbox, 18 decisions, full coverage | ✅ |
| AC3 | `make inbox` before/after on the template: the same 18 open items; SessionStart hook: same dates shown and same hidden count; fixture: 3 open, 2 snoozed, 3 closed, oldest first, expired snooze back, future one hidden; an unmigrated project reads the same; guard-review-brief blocks without the index and passes with `make closed`; `make changelog` newest first then legacy | ✅ |
| AC4 | memory-check: duplicate D-id, unknown status, old file back; decision-next skips taken ids; doctor warns on a project still on single files; after the AC1 merge, both branches took D2 and memory-check says so | ✅ |
| AC5 | `make new` and `make adopt`: one folder per kind with its README, D1 as a file, no single memory file, no template changelog; doctor's memory section clean | ✅ |

Other checks:
- `make doctor`: clean (memory section lists the folders). `make skills-check`: 16 skills, 0 errors.
- `py_compile` of every hook and script with the system Python 3.9.6: ok.
- `make harness-harvest SRC=../sandbox`: 8 candidates, the same 8 as the 0.3.3 script on the same project.
- `harness-sync status` against GlobalHealth: adds `_memory.py`, `memory-migrate.py` and the new READMEs, removes
  the seven retired templates, no conflicts.
- Dogfood: this template migrated with `make memory-migrate` (36 inbox, 18 decisions, 12 research topics, 4
  meta-improvements); `CHANGELOG.md` rendered byte-identical before the 0.4.0 fragment.
- GlobalHealth, on a copy (its repo untouched): 27 inbox, 39 closed, 18 decisions, 8 meta-improvements, 13 research
  topics, full coverage, `CHANGELOG.md` byte-identical. The inbox goes from 5 open to 16: 11 `- [date]` bullets had
  been appended under `## Closed` with no closing mark, so the old hook never showed them. The dry run lists each.

## Defect found while verifying (fixed in this PR)
Under `## Closed`, GlobalHealth parks an item with "💤 Decisión de … (2026-10-12): se queda…": the date is when it
was parked. The first parser read it as "snoozed until 2026-10-12" and reopened it. Now a 💤 under Closed only comes
back with a future date; otherwise it is `snoozed` with no date. The fixture carries the case.

## Deviations from the approved plan
- **Readers parse both layouts.** Not written in the plan. Without it, `make harness-update` would bring hooks that
  read only the folders into a project that has not migrated yet, and the inbox hook and the review guard would go
  silent until the migration ran.
- **A half-migrated project is merged, not refused.** The plan's risk said the script refuses when the folders hold
  entries it did not write. It dedupes by date and title instead, so re-running after a branch brought an old file
  back only adds what is new. That is what the idempotence case exercises.

## Debt
- Citations `research.md#<id>` inside migrated records stay as written (the content is moved, never rewritten).
  `research/<id>.md` is the same name and docs/memory.md says so.
- A research topic edited by two branches still merges as ordinary text. Rare, and not a structural conflict.
- The template's own CHANGELOG.md is rendered in this PR because every template PR is a release (it bumps VERSION).
  In projects the rule is: render on main or in a release PR.
