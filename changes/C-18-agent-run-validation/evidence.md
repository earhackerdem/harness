# Evidence — C-18-agent-run-validation

## Red before green
`check.sh .` on the red commit (`test(C-18)`, eb46899, code of 0.4.5): **65 WRONG, 2 ok**, exit 1 (no gate, no recipe, the template
without setup or cases, no skill names the gate, no docs, no research, version 0.4.5; the 2 ok are the human's box the template
already had and check.sh's own bash 3.2 syntax). A test bug of the red (the helper took `--stage` for the folder) got its own
`test:` commit (fd493da) before the green.

## Green
`/bin/bash check.sh .` on this branch: **144/144 ok**, exit 0 (67 before the review, 1 added by the validation run, 46 by the
review, 17 by AC7, 13 by its validator). Output: `validation/check.txt`. `make validation-check` on C-18: ready, 33 cases over 7
criteria (26 PASS, 7 FIXED).

| AC | Cases | Result |
|---|---|---|
| AC1 | the template has `## Setup`, `Ready when:`, `Run:`, the six-column header, the human's `[ ]` box, the six categories | ✅ |
| AC2 | all resolved → exit 0 «ready» (also through `make validation-check CHANGE=`, rc and text checked) · pending, FAIL, a missing screenshot → exit 1 naming each · FIXED/ESCALATED without a reference or with a placeholder, `OK` · PASS with no evidence file (`—`, `TBD`, `3/3 passed`, a folder) or a gitignored one · unreadable or non-UTF-8 file and no folder → exit 2 with a message | ✅ |
| AC3 | a story criterion without its section (also written as a list item) · only the happy case (names the six) · boundary+invalid only (names the other four, not those) · N/A without reason or «n/a» · unknown category · a reason with «;» · no happy · duplicate id · id outside its criterion · no Setup · no `Ready when:`/`Run:` (also a nested `<slug>` placeholder) · `Commands: none — <reason>` valid · `STAGE=cases` pending passes, gap fails · `<placeholder>` · no `story.md` · an HTML comment does not count · capital category, bold headers, `### Setup`, `~~~`, an `#### AC3.1` subheading still pass | ✅ |
| AC4 | untracked → skipped and said · git missing → said · Expected changed after commit → exit 1 naming it · `(revised: <reason>)` passes, `(revised: )` does not · after a pure rename, and after an archive that rewrites the file in the same commit (git `--follow` loses it; the slug keeps it) · a committed case deleted or renumbered → exit 1 unless `Removed: <id> — <reason>` · a row first committed with its result → warning | ✅ |
| AC5 | epe-3-execute (cases as their own `test:` commit with `STAGE=cases`, `## Setup`, FIXED with the tester's red under `test→impl`, ESCALATED, screenshot, Playwright, development flavor), epe-5-apply, epe-autopilot, epe-4-review (Setup, screenshot, FIXED, ESCALATED each), epe-6-archive, OpenSpec rules and tasks, PR template, AGENTS.md, docs/epe-cycle.md | ✅ |
| AC6 | stdlib-only imports · python 3.8 grammar (`ast.parse(feature_version=(3, 8))`) · runs on `/usr/bin/python3` 3.9.6 · check.sh run by `/bin/bash` 3.2.57 · docs/validation.md (primary sources inline) and memory/research/edge-cases.md | ✅ |

## The validation run (C-18 dogfoods its own gate)
`validation.md` of this change uses the new format. Writing it found **one defect**, at its first `STAGE=cases` check (before the
green commit): AC1's and AC5's `Not applicable: all — …` reasons contain «;», and the gate split them into «unknown category»
items. Red (c82f95c, 1 WRONG / 67 ok), fix (a «;» starts a new item only before `<word> —` or a lone word), green → row AC3.7
`FIXED`. Then the human's three steps, walked by the agent first: a `PASS` set back to `pending`, the `Not applicable:
interruption …` line deleted, AC2.1's `Expected` changed → the gate printed the three categories that line excused, «AC2.1: no
agent result (pending)» and «AC2.1: Expected changed after it was committed»; restored → ready. After the review: five rows added
`pending` in the fix commit (285988c) and filled after it, among them AC2.5 `permission`, which the first version excused with
«no roles» while an unreadable file crashed the gate. Final: `make validation-check` «ready for the human — 27 cases over 6
criteria (21 PASS, 6 FIXED)».

**Not followed by C-18 itself:** the rule «cases committed alone before the first red» did not exist yet when this change began.
Its cases were first written as `check.sh` (the red, eb46899, from the story); `validation.md` was written after the gate and first
committed with the green (a22c6c6), every result `pending`. The gate's drift check covers the result, not the code.

## Its measured birth: the first real run (odoo-harness PR #37, 2026-11-01) and AC7
Another session ran the method on a read-only board of a git panel (`origin/feat/panel-tablero-por-commit`, 19f224d), ~30 min:
setup 2 min; 11/11 cases of its `validation.md` ✅, each with its screenshot looked at (17 distinct across both parts); 39 break cases from the story; final run
**51 ok · 0 NO · 7 obs**; **4 real defects**, each red → green (one medium overflow and a leaking timeout message seen only in
the screenshots; «hace 1 días»; a 256 KB + 1 boundary that contradicted itself); 7 observations with no expected, escalated.
Its `validation.md` lacked four things to be run as written: a fixture for cases that cannot touch real data, the exact
meaning of each named datum, how to mask screenshots, and expecteds as data. Its first NOs were the script's own. Recorded in
`memory/research/edge-cases.md`. The deferred Playwright-report cross-check stays deferred: that run had false NOs from its
script, not a `PASS` row its run contradicted.
C-18 took it as **AC7**: red 10d543d (**15 WRONG / 116 ok**), green ffb7830 (**131/131**): `Fixture:` and `Masking:` required in
`## Setup` (value or `none — <reason>`), a warning for an `Expected` with no verifiable datum, and `Data:`, exact expecteds and
a smoke run of the script in the template, docs and `epe-3-execute`. Not gated, on purpose: the glossary (a reader judges it)
and the smoke run (a habit; its failures look like the system's). Measured on C-18's own `validation.md`, written before the
warning existed: it flags **12 of its 27** older `Expected` cells; left as they are (rewriting them would be drift).
**One validator over the AC7 diff** (8 files, +131/−6: small, so one reviewer, not a round; `make closed` in its brief): 6
defects reproduced + 1 opinion, red ad937b9 (**13 WRONG / 131 ok**), fix 8e0f93b (**144/144**): «n/a», «-», «none.» and «none —
none» were accepted as `Fixture:`/`Masking:`; `**Fixture**:` and `+`/`1.` bullets were refused; a date inside `(revised: …)` or
an «AC1.1» reference silenced the warning, while a /path or **bold** exact text was flagged; `epe-3-execute` lacked `Data:` and
the exact expected; the template's agent notes sat where the approver reads (now an HTML comment) and one placeholder closed
twice; the research labelled [VERIFIED] the four gaps that only the orchestrator's summary states (now NOT VERIFIED) and «17
screenshots» for 11 cases (17 distinct across both parts). Not changed: a value on the next nested line (low; the label and its
value go on one line, as for `Ready when:`); the source repo is private (said in the research note).

## On the real case
odoo-harness `main` (3f2d29f, read only, 2026-11-01): three archived `validation.md` in the old format →
`panel-tablero-por-commit` 6 problems (no criterion sections: its steps are numbered by topic, not by AC), `panel-ramas-v2` 29,
`etapas-arrastrar` 36 (no Setup, no cases, no categories). The gate refuses what used to be handed over. The first real run of the
method (odoo-harness PR #37, another session) will measure the friction of filling it; not waited for.

Other checks: C-10 (`.claude/hooks`), C-11, C-14, C-15, C-16 `check.sh <root>`, C-12 and C-13 `check.sh .claude/hooks` pass;
`scripts/doctor.sh` «everything checks out»; `skills-check.py` 17 skills, 0 errors; `check-memory.py` no leads.

## Adversarial review (one round, three finders, the agent as gate by delegation)
Lenses: correctness/tests (breaking the gate), house/constraints, criteria/substance; `make closed` in the brief
(scratchpad `review-brief.md`). 27 findings, ~22 after dedupe; validated by reproduction as red first (8a0d4f8: **32 WRONG / 81
ok**), then 285988c → 113/113, then a hardened fixture (b958f28: the pre-fix gate fails it, the fixed one passes) → 114/114.
- **high** · a committed case could be deleted or renumbered and the gate never noticed → history kept per case; `Removed: <id> —
  <reason>`;
- **high** · the summary said «every one run by the agent», which the gate cannot know, and hid escalations → counts PASS/FIXED/
  ESCALATED, names the escalated cases, says the artifacts are the proof;
- **medium** · evidence that is not a file (`—`, `TBD`, a folder) passed, and output with a `/` (`3/3`, `/web/…`) was refused →
  a `PASS`/`FIXED` names at least one existing file, not gitignored; output may go next to it;
- **medium** · archiving and rewriting in one commit lost the anchor → the history is every `validation.md` of the slug;
- **medium** · placeholders (`FIXED <commit>`, `TODO`, a nested `<slug>` in `Run:`) passed; a `FIXED` sha not in the repo → warning;
- **medium** · unreadable / non-UTF-8 file → traceback; now exit 2 with a message (and C-18's own `permission` excuse became a case);
- **medium** · pytest-playwright needs Python ≥ 3.10 on PyPI (the playwright.dev page still says 3.8) → docs and research;
- **medium** · `check.sh` matched «NOT ready» as «ready» for the make recipe → rc and text checked, `STAGE` through make too;
- **medium** · the skills disagreed on when the cases are committed, and C-18 broke it → their own `test(<slug>): validation
  cases` commit; the docs say the gate proves «before the result», not «before the code»; declared above;
- **low** · story criteria as list items, HTML comments, capital categories, bold headers, `### Setup`, `~~~`, `#### AC1.1`
  subheadings, «n/a» as a reason, git missing → handled; content flavor scoped in deliverables and autopilot; stale citers
  (epe-6-archive «exploratory pass», OpenSpec rules and tasks, PR template) and the `Run:` path after archiving → updated; a
  defect's red under `test→impl` is the tester's; AC5 checks extended to the other skills; HTSM date; sources inline in the docs.
- **deferred** · cross-checking `PASS` rows against Playwright's JSON report → `memory/closed/2026-11-01-c18-playwright-report-crosscheck.md`;
  adopted repos cite `docs/<x>.md` but receive `docs/harness/<x>.md` (pre-existing, every skill) →
  `memory/closed/2026-11-01-c18-adopt-docs-paths.md`; evidence names with spaces → documented as «no spaces».
A single round does not prove there is nothing; it proves that round did not see it.

## Declared
- The gate cannot prove the agent ran a case; it proves a result and an artifact that reaches the PR exist, that no committed case
  vanished and that the expectation did not drift after it was committed.
- No python 3.8 interpreter on this machine: the 3.8 grammar is checked with `ast`, the run is on 3.9.6. Linux and WSL were not
  run here; the gate uses only the stdlib, `git` and `os.path`.
- Shell writes: one-line `python3` replace in `scripts/validation-check.py` during the green (the `Run:` label needs its colon)
  instead of Edit; in the repo everything else went through Edit/Write (scratch copies under the session scratchpad aside).
