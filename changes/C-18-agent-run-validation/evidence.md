# Evidence — C-18-agent-run-validation

## Red before green
`check.sh .` on the red commit (`test(C-18)`, eb46899, code of 0.4.5): **65 WRONG, 2 ok**, exit 1 (no gate, no recipe, the template
without setup or cases, no skill names the gate, no docs, no research, version 0.4.5; the 2 ok are the human's box the template
already had and check.sh's own bash 3.2 syntax). A test bug of the red (the helper took `--stage` for the folder) got its own
`test:` commit (fd493da) before the green.

## Green
`/bin/bash check.sh .` on this branch: **68/68 ok**, exit 0 (67 + 1 added by the validation run below).

| AC | Cases | Result |
|---|---|---|
| AC1 | the template has `## Setup`, `Ready when:`, `Run:`, the six-column header, the human's `[ ]` box, the six categories | ✅ |
| AC2 | all resolved → exit 0 «ready» (also through `make validation-check CHANGE=`) · pending, FAIL, a missing screenshot → exit 1 naming each · FIXED/ESCALATED without a reference, `OK` · PASS with no evidence · exit 2 without `validation.md` or folder | ✅ |
| AC3 | a story criterion without its section · only the happy case (names the six) · boundary+invalid only (names the other four, not those) · N/A without reason · unknown category · a reason with «;» · no happy · duplicate id · id outside its criterion · no Setup · no `Ready when:`/`Run:` · `Commands: none — <reason>` valid · `STAGE=cases` pending passes, gap fails · `<placeholder>` · no `story.md` | ✅ |
| AC4 | untracked → skipped and said · Expected changed after commit → exit 1 naming it · `(revised: <reason>)` passes, `(revised: )` does not · after a rename into `_archive/` still seen · a row first committed with its result → warning naming it | ✅ |
| AC5 | epe-3-execute (`STAGE=cases`, `## Setup`, FIXED, ESCALATED, screenshot, Playwright), epe-5-apply, epe-autopilot, epe-4-review, AGENTS.md, docs/epe-cycle.md | ✅ |
| AC6 | stdlib-only imports · python 3.8 grammar (`ast.parse(feature_version=(3, 8))`) · runs on `/usr/bin/python3` 3.9.6 · check.sh run by `/bin/bash` 3.2.57 · docs/validation.md and memory/research/edge-cases.md | ✅ |

## The validation run (C-18 dogfoods its own gate)
`validation.md` of this change uses the new format: `STAGE=cases` passed and the cases were committed with every result `pending`
(a22c6c6) before any was run. Writing it found **one defect**, at its first `STAGE=cases` check (before the green commit): AC1's
and AC5's `Not applicable: all — …` reasons contain «;», and the gate split them into «unknown category» items. Red (c82f95c, 1 WRONG / 67 ok), fix (a «;» starts a new item only before
`<word> —` or a lone word), green 68/68 → row AC3.7 `FIXED`. Then the human's three steps, walked by the agent first: a `PASS` set
back to `pending`, the `Not applicable: interruption …` line deleted, AC2.1's `Expected` changed → the gate printed, in that
order, the three categories that line excused, «AC2.1: no agent result (pending)» and «AC2.1: Expected changed after it was
committed («exit 0, «ready»» → «exit 0»)»; restored → `make validation-check` «ready for the human — 22 cases over 6 criteria».

## On the real case
odoo-harness `main` (3f2d29f, read only, 2026-11-01): three archived `validation.md` in the old format →
`panel-tablero-por-commit` 6 problems (no criterion sections: its steps are numbered by topic, not by AC), `panel-ramas-v2` 29,
`etapas-arrastrar` 36 (no Setup, no cases, no categories). The gate refuses what used to be handed over. The first real run of the
method (odoo-harness PR #37, another session) will measure the friction of filling it; not waited for.

Other checks: C-10 (`.claude/hooks`), C-11, C-14, C-15, C-16 `check.sh <root>`, C-12 and C-13 `check.sh .claude/hooks` pass;
`scripts/doctor.sh` «everything checks out»; `skills-check.py` 17 skills, 0 errors; `check-memory.py` no leads.

## Declared
- The gate cannot prove the agent ran a case; it proves a result and its artifact exist and that the expectation did not drift.
- No python 3.8 interpreter on this machine: the 3.8 grammar is checked with `ast`, the run is on 3.9.6.
- Linux and WSL were not run here; the gate uses only the stdlib, `git` and paths through `os.path`.
- One shell write slipped in during the green: a one-line `python3` replace in `scripts/validation-check.py` (the `Run:` label
  now needs its colon) instead of Edit; the content is in the green commit and covered by the check.
