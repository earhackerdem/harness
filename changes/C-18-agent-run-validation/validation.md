# Validation — C-18-agent-run-validation

For: Saúl Pérez (author). About 10 minutes, in a terminal at the root of this branch. **The agent ran every case below before
you got this file** (`make validation-check CHANGE=changes/C-18-agent-run-validation` → ready); your boxes are yours.

## What changes, in one sentence
The agent can no longer hand you a `validation.md` it has not run: each criterion needs cases that try to break it, each case
needs the agent's result with its screenshot or output, and `make validation-check` refuses otherwise.

## Setup
Commands: none — the gate is a python3 script; there is no system to start.
- Ready when: `python3 -V` prints 3.8 or later
- Run: `bash changes/C-18-agent-run-validation/check.sh .` (each case below is one of its lines; its output is in
  `validation/check.txt`)
- Fixture: `check.sh` builds every `validation.md`, story and git history it needs in a temporary folder and deletes it on exit
- Masking: none — no real data: the fixtures are invented and the odoo-harness run is quoted only as counts
- Data: «the gate» = `scripts/validation-check.py`; «the template» = `.agents/skills/epe-0-new/templates/development/validation.md`

## Check steps (one per acceptance criterion)

### AC1 — A validation the agent can run
1. Open `.agents/skills/epe-0-new/templates/development/validation.md`.
- [ ] You see a `## Setup` block (commands, `Ready when:`, `Run:`), your `[ ]` box per criterion, and below it the agent's
  table with its own result column.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC1.1 | happy | grep the template for `## Setup`, `Ready when:`, `Run:`, the six-column header, the human box, the six categories | all present | PASS | validation/check.txt |
Not applicable: all — a template people read; AC2 and AC3 run the gate over filled copies of it.

### AC2 — The gate refuses an unrun case
1. Run `make validation-check CHANGE=changes/C-18-agent-run-validation`.
- [ ] You see «ready for the human» on the last line.
2. In this file, change any `PASS` below to `pending` and run it again (then undo it).
- [ ] You see «✗ AC…: no agent result (pending)» and «NOT ready».

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC2.1 | happy | every case PASS / FIXED / ESCALATED with its evidence on disk | exit 0, «ready» | PASS | validation/check.txt |
| AC2.2 | invalid | one `pending`, one `FAIL`, one PASS whose `validation/AC1.1.png` is missing | exit 1 naming each case and why | PASS | validation/check.txt |
| AC2.3 | boundary | `FIXED` and `ESCALATED` with no reference; a result `OK`; PASS with an empty evidence | exit 1 naming each | PASS | validation/check.txt |
| AC2.4 | zero-many | a folder without `validation.md`; a folder that does not exist | exit 2, saying which | PASS | validation/check.txt |
| AC2.5 | permission | `validation.md` unreadable (`chmod 000`); not UTF-8 (found by the review: the earlier «no roles» excuse hid it) | exit 2 with a message, no traceback | FIXED 285988c (red 8a0d4f8) | validation/check.txt |
| AC2.6 | invalid | evidence with no file (`—`, `TBD`, `3/3 passed`, a folder), a gitignored file, `FIXED <commit>` (found by the review) | exit 1 naming the case | FIXED 285988c (red 8a0d4f8) | validation/check.txt |
Not applicable: interruption — a one-shot read-only script, re-running it gives the same answer; dependency — python3's
standard library only (git is AC4's).

### AC3 — The gate refuses a criterion nobody tried to break
1. In this file, delete the line that starts `Not applicable: interruption` under AC2 and run the gate (then undo it).
- [ ] You see «✗ AC2: interruption — no case and no «Not applicable: …»» for each category that line excused.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC3.1 | happy | each of the six categories a case or a reason | exit 0 | PASS | validation/check.txt |
| AC3.2 | zero-many | a story criterion with no section; a criterion with only its happy case | exit 1 naming AC3; naming the six for AC2 | PASS | validation/check.txt |
| AC3.3 | boundary | AC1 with `boundary` and `invalid` only | names the other four, not those two | PASS | validation/check.txt |
| AC3.4 | invalid | `Not applicable: dependency` with no reason; an unknown category `colour`; no happy case; an id twice; `AC1.9` under AC3; no Setup, no `Ready when:`/`Run:`; a `<placeholder>` | exit 1 naming each | PASS | validation/check.txt |
| AC3.5 | state | `STAGE=cases` with every result pending; the same with a category unaccounted | exit 0; exit 1 naming it | PASS | validation/check.txt |
| AC3.6 | dependency | no `story.md` (the OpenSpec engine) | criteria taken from validation.md, and said | PASS | validation/check.txt |
| AC3.7 | hostile-string | a reason that contains «;» (found by `STAGE=cases` on this very file: AC1's and AC5's reasons) | read as one reason, not as an unknown category | FIXED a22c6c6 (red c82f95c) | validation/check.txt |
Not applicable: interruption — read-only, one shot; permission — no roles.

### AC4 — Expected comes from the criterion, not from what was observed
1. In this file, change the `Expected` of AC2.1 to «exit 0» and run the gate (then undo it).
- [ ] You see «✗ AC2.1: Expected changed after it was committed».

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC4.1 | happy | commit the cases pending, then change one `Expected` | exit 1 naming the case | PASS | validation/check.txt |
| AC4.2 | boundary | `(revised: <reason>)`; `(revised: )` with no reason | the first passes, the second does not | PASS | validation/check.txt |
| AC4.3 | zero-many | the file not yet tracked by git | the check is skipped and the output says so | PASS | validation/check.txt |
| AC4.4 | state | the folder renamed into `_archive/` after the drift | the drift is still seen | PASS | validation/check.txt |
| AC4.5 | round-trip | a row first committed with its result already | passes with a warning naming it | PASS | validation/check.txt |
| AC4.6 | dependency | git missing from PATH (found by the review) | said as «git is not available», the git checks skipped | FIXED 285988c (red 8a0d4f8) | validation/check.txt |
| AC4.7 | zero-many | a committed case deleted, or renumbered AC3.3 → AC3.03 (found by the review) | exit 1 naming it, unless «Removed: <id> — <reason>» | FIXED 285988c (red 8a0d4f8) | validation/check.txt |
| AC4.8 | interruption | the folder archived and the file rewritten in the same commit (found by the review) | the drift is still seen | FIXED 285988c (red b958f28, run against 8a0d4f8's gate) | validation/check.txt |
Not applicable: invalid — the input is git history the gate reads itself (malformed tables are AC3's); permission — git runs as
whoever runs the gate, there is no access the gate grants or checks.

### AC5 — Hooked where the validation is handed over
1. Open `.agents/skills/epe-3-execute/SKILL.md` and find «Before the first task» and Final verification step 2.
- [ ] You see the cases written from the story before the code, then setup → every case → screenshots → FIXED/ESCALATED →
  `make validation-check`.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC5.1 | happy | grep epe-3-execute, epe-5-apply, epe-autopilot, epe-4-review, AGENTS.md, docs/epe-cycle.md | each names `make validation-check`; epe-3-execute `STAGE=cases`, Setup, FIXED, ESCALATED, screenshot, Playwright | PASS | validation/check.txt |
Not applicable: all — skill text read by agents; what it prescribes is executed by AC2-AC4's gate.

### AC6 — Portable and written where people read it
1. Open `docs/validation.md`.
- [ ] You can tell how a project fills `## Setup`, what each of the six categories asks, and when property-based or mutation
  testing is worth it.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC6.1 | happy | the gate's imports; `ast.parse(feature_version=(3, 8))` | standard library only; valid 3.8 grammar | PASS | validation/check.txt |
| AC6.2 | boundary | run the gate on the system python (3.9.6 here, the oldest installed) and `check.sh` with `/bin/bash` 3.2 | both run | PASS | validation/check.txt |
| AC6.3 | dependency | no Node, no pip: nothing beyond python3 and git | runs | PASS | validation/check.txt |
| AC6.4 | round-trip | docs/validation.md and memory/research/edge-cases.md name the categories, Playwright platforms with dates, property/mutation | all there | PASS | validation/check.txt |
Not applicable: invalid — covered by AC2/AC3 for the gate's input; zero-many — one script, one file; interruption — read-only;
permission — no roles.

### AC7 — What the first real run was missing
1. Open the template and find `Fixture:`, `Masking:` and `Data:` under `## Setup`.
- [ ] You can tell, for your next project, where the cases that must not touch real data run and how screenshots get masked.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC7.1 | happy | a Setup with `Fixture:` and `Masking: none — only fixture data is on screen` | exit 0, «ready» | PASS | validation/check.txt |
| AC7.2 | invalid | Setup without `Fixture:` and `Masking:`; `Masking: none` with no reason | exit 1 naming «Fixture:» and «Masking:» | PASS | validation/check.txt |
| AC7.3 | boundary | `Expected` «refused, nothing saved» (no datum) next to «254 and 255 saved» and «name is required» | a «⚠ … verifiable» line naming `AC1.6`, not `AC1.2` nor `AC1.3`; exit 0 | PASS | validation/check.txt |
| AC7.4 | state | the same file at `STAGE=cases` | the «⚠ … verifiable» line shows there too | PASS | validation/check.txt |
| AC7.6 | invalid | `Fixture:` «n/a», «-», «none.», «none — none»; `**Fixture**:` and a «+» bullet; a date inside `(revised: …)`; a /path or **bold** text as the expectation (found by the validator) | the first four exit 1 naming «Fixture:»; the bullets are read; the date does not silence the warning; the path and the bold do | FIXED 8e0f93b (red ad937b9) | validation/check.txt |
| AC7.5 | round-trip | grep the template, `docs/validation.md`, `epe-3-execute` and `memory/research/edge-cases.md` | «Fixture:», «Masking:», «Data:», «smoke run», «exact», «PR #37», «51 ok» each found | PASS | validation/check.txt |
Not applicable: zero-many — one Setup per file; interruption — read-only, one shot; permission — no access the gate grants or
checks; dependency — no service: the lines are read from the file.

## What it does NOT do yet (boundary)
- It does not run Playwright: each project brings its own; the harness only reads what the agent left.
- It cannot prove the agent ran a case; it proves a result and an artifact exist, and that the expectation did not drift.
- The content flavor keeps its old validation (its adversary is the cold reader).
- The markers stay in English (`## Setup`, `Ready when:`, `Not applicable:`, `PASS`), like `Status: APPROVED` (D9), even in a
  Spanish `validation.md`.

## How to report a problem
Comment on the PR with the case (e.g. AC3.4) and the gate's output.
