# Validation — C-23-esfuerzo

For: Saúl Pérez (author). About 10 minutes, in a terminal at the root of this branch. **The agent ran every case below before you
got this file** (`make validation-check CHANGE=changes/C-23-esfuerzo` → ready); your boxes are yours.

## What changes, in one sentence
`make model-profile MODELS=economy` now also fixes the effort at `medium` and the bare command says which effort will really apply,
`browser-runner` runs at `low`, a headless child can be launched at a chosen effort (and shows how much of the 5-hour window it
used), and the docs carry what was measured and the rule for choosing a level.

## Setup
Commands: none — one python script, one bash launcher, one agent file and docs; there is no system to start.
- Ready when: `python3 -V` prints 3.8 or later and `/bin/bash --version` answers
- Run: `env -u ORCH_MODEL -u ORCH_ADVISOR -u ORCH_CLAUDE bash changes/C-23-esfuerzo/check.sh .` (output in `validation/check.txt`);
  `make checks` for the whole repo (output in `validation/checks.txt`); the real pass is in `validation/real-pass.txt`
- Fixture: `check.sh` builds a fake root, a fake HOME, a fake `claude` and a synthetic transcript in a temporary folder and deletes
  it on exit; the real pass used a scratch folder and your real settings read-only
- Masking: none — no real data; your `~/.claude/settings.json` is only read, and never written
- Data: «the fake root» = a folder with `.claude/settings.local.json`; «the fake HOME» = a folder with `.claude/settings.json`

## Check steps (one per acceptance criterion)

### AC1 — `economy` also fixes the effort, with the same protection; `show` says what resolves
1. Run `make model-profile` in this checkout.
- [ ] You see `effortLevel:` and `effort in effect:`, and that line agrees with `claude -p "/effort status"` (it did here: `high`).

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC1.1 | happy | `economy` on a fake root with no local file, a fake HOME at `high` | file has `model: sonnet`, `advisorModel: opus`, `effortLevel: medium`; the HOME file byte-identical; the written line names the effort | PASS | validation/check.txt |
| AC1.2 | permission | local file with a hand-set `effortLevel: high`: `economy`, then `FORCE=1 economy` | exit 2 naming `effortLevel: high`, file unchanged; with FORCE it is replaced and the line says `default` will not restore it | PASS | validation/check.txt |
| AC1.3 | boundary | `default` on `effortLevel: medium` (economy's) and on a hand-set `high` | the first is removed with model and advisor; the second kept and named «effortLevel: high kept» | PASS | validation/check.txt |
| AC1.4 | invalid | `effortLevel: max` in the user file; `CLAUDE_CODE_EFFORT_LEVEL=0` | `max` is not accepted in settings → «the model's default»; the variable at any non-empty value still warns | PASS | validation/check.txt |
| AC1.5 | zero-many | no file and no variable sets an effort | `effort in effect: the model's default`, and the line says `/effort status` is the authority and `--effort` is invisible | PASS | validation/check.txt |
| AC1.6 | dependency | user `high`, local `medium`; user per-model `high` with local general `medium`; `CLAUDE_CODE_EFFORT_LEVEL=low`; model `opus` with only a user general level | `medium` (local); `medium` (local beats user per-model); `low` (the variable, named); the model's default (a user general level does not count for Opus) | PASS | validation/check.txt |
| AC1.7 | state | the real pass: your real user settings, model alias `opus`, `modelSettings` keyed `claude-opus-5-5` (found by the agent's pass beyond the table) | `high`, as `/effort status` says | FIXED b37a541 (red babcbda) | validation/real-pass.txt |
Not applicable: interruption — the write path is C-19's atomic rename, unchanged.

### AC2 — `browser-runner` runs at `low`
1. Open `.claude/agents/browser-runner.md`.
- [ ] The frontmatter has `model: haiku` and `effort: low`.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC2.1 | happy | parse the frontmatter of the five agents; grep the hooks and scripts for any frontmatter validation | `effort: low` next to `model: haiku`; the other four have no `effort:`; nothing validates the keys | PASS | validation/check.txt |
Not applicable: all — one frontmatter key, no input; AC2.1 reads it.

### AC3 — `orchestrate.sh` takes an effort for the child and shows the 5-hour window
1. Run `ORCH_EFFORT=extreme bash scripts/orchestrate.sh launch . x.md n`.
- [ ] It exits 2 and says what is accepted, and nothing was created.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC3.1 | happy | fake `claude`, `ORCH_EFFORT=high launch` | argv has `--effort high`; meta `effort=high`; unset or empty → no `--effort` | PASS | validation/check.txt |
| AC3.2 | boundary | each of low, medium, high, xhigh, max | accepted, `--effort <level>` and `effort=<level>` | PASS | validation/check.txt |
| AC3.3 | invalid | `extreme`, `HIGH`, `3`, `high low` | exit 2, names low\|medium\|high\|xhigh\|max, no `.meta`, `.jsonl` or child | PASS | validation/check.txt |
| AC3.4 | interruption | `resume` of an `effort=high` child; a second run's window after a resume | `--effort high` again with `--resume`; the window counts only the resumed run (30% → 35%, not 13%) | PASS | validation/check.txt |
| AC3.5 | zero-many | a transcript with no `rate_limit_event`; one with a single event; events without `five_hour` and a malformed line | no window line and exit 0; `7% → 7%`; no crash | PASS | validation/check.txt |
| AC3.6 | dependency | `launch` with a fake child emitting 0.13, 0.17, 0.21; and a real `claude -p` child at `ORCH_EFFORT=low` | the FINISHED summary and `progress` show `5h window: 13% → 21%`; the real child answered `/effort status` with `low` | PASS | validation/real-pass.txt |
| AC3.7 | hostile-string | a transcript whose utilization is `NaN`, and one whose value is `13` (found by the review) | `progress` exits 0 and prints its RESULT line; no `5h window` line, never `1300%` | FIXED 4aaa471 (red 15e1d8c) | validation/check.txt |
Not applicable: permission — no roles; the child's deny list and hooks are C-17/C-22's and unchanged.

### AC4 — `docs/models.md` has an effort section
1. Open `docs/models.md § The effort level`.
- [ ] You find the precedence, the numbers with their n and limits, the four questions, and the sources with dates.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC4.1 | happy | greps over docs/models.md and the research record | precedence, n = 2, [VERIFIED]/[OPINION], 50 % / 24 %, xhigh, the four questions, both URLs with 2026-09-25 and 2026-11-04, `epe-4-review` left alone, `browser-runner` tied to `low` | PASS | validation/check.txt |
Not applicable: all — documentation: no input; AC4.1 reads it. One thing to check by eye: the four questions are attributed to the guide, not to Thariq's article, which has no `xhigh` rule.

### AC5 — `epe-orchestrator` says model and effort
1. Open `.agents/skills/epe-orchestrator/SKILL.md`, the launch step, and `brief.md`.
- [ ] The default is `medium`, `high` is for security, data or money, and the brief has a «Model and effort» line.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC5.1 | happy | greps over SKILL.md, brief.md and docs/models.md | `ORCH_EFFORT` with `medium`; `high` with security; a brief line with model and effort; the headless line names `ORCH_EFFORT` | PASS | validation/check.txt |
Not applicable: all — instructions: no input; AC5.1 reads them.

### AC6 — Released as 0.5.2, with its record
1. Run `make checks`.
- [ ] The last line says 14 checks · 0 WRONG · 0 failed.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC6.1 | happy | VERSION, harness.json, changelog.d, meta-improvement (`applied`), journal, CLAUDE.md greps | 0.5.2; entries present | PASS | validation/check.txt |
| AC6.2 | dependency | `make checks`, `ORCH_*` unset | the total line `14 checks · 1458 ok · 0 WRONG · 0 failed` (revised: the review added 10 cases to C-23's check, 1448 → 1458) | PASS | validation/checks.txt |
| AC6.3 | state | the Makefile help, the script's usage error and `docs/epe-cycle.md` that described the profile as model + advisor (found by the review) | each says `effort` (Makefile, usage error, epe-cycle.md) | FIXED 4aaa471 (red 15e1d8c) | validation/check.txt |
Not applicable: boundary — a version string; invalid — no input; zero-many — no input; interruption — nothing runs beyond AC6.2; permission — no roles.

### AC7 — What does not enter stays out
1. Run `git diff --stat origin/main...HEAD`.
- [ ] Nothing under `.agents/skills/epe-4-review/`, nothing outside the repo.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC7.1 | happy | `git diff --name-only origin/main...HEAD -- .agents/skills/epe-4-review`; the user's settings file compared before and after `economy`; the client-name grep over the diff, the commit messages and the PR text (list kept outside the repo) | no file; byte-identical; 0 lines | PASS | evidence.md |
Not applicable: all — a negative scope: AC7.1 proves the absence.

## What this does NOT do yet, and how to report a problem
- `show` is an estimate: it cannot see `/effort` or `--effort`, and assumes a per-model level beats the general one inside a file
  (the part of the official page read does not say). `claude -p "/effort status"` is the authority.
- Not measured: `high` on a diff with hard-to-reach defects; `low` on clicks beyond one panel (n = 2 each).
- A problem: a comment on the PR with the case id (`AC3.3`) and what you saw.
