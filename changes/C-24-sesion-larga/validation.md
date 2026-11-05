# Validation — C-24-sesion-larga

For: Saúl Pérez (author). About 5 minutes, in a terminal at the root of this branch. **The agent ran every case below before you
got this file** (`make validation-check CHANGE=changes/C-24-sesion-larga` → ready); your boxes are yours.

## What changes, in one sentence
At session start the hook now counts how many times *this* session has compacted and, from 3, asks the agent to tell you
`/epe-memory` and then `/clear`; the orchestrator skill does the same for the main session; and the finding that switching skills off does
not save tokens is on record.

## Setup
Commands: none — one python hook, one skill, docs; there is no system to start.
- Ready when: `python3 -V` prints 3.8 or later and `/bin/bash --version` answers
- Run: `env -u ORCH_MODEL -u ORCH_ADVISOR -u ORCH_EFFORT -u ORCH_STALL_S bash changes/C-24-sesion-larga/check.sh .` (output in
  `validation/check.txt`); `make checks` for the whole repo (`validation/checks.txt`); the real pass is in `validation/real-pass.txt`
- Fixture: `check.sh` builds a fake HOME whose project folder is named from the *resolved* cwd, and a synthetic `compactions.jsonl`, in a
  temporary folder it deletes on exit; the real pass reads your real log read-only and copies one real row into a scratch HOME
- Masking: transcript paths are masked in the evidence
- Data: «the fake HOME» = a folder with `.claude/projects/<slug>/compactions.jsonl`

## Check steps (one per acceptance criterion)

### AC1 — `notify` counts the current session and asks for a fresh start from 3
1. Run `printf '{"cwd":"'"$PWD"'","session_id":"<an id of your own log>"}' | python3 .claude/hooks/memory-compaction.py notify`.
- [ ] With fewer than 3 rows of that id you see only the old sweep notice (or nothing); with 3 or more you also see the `⏳ N compactions
  in this session` line that names `/epe-memory` and `/clear`.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC1.1 | happy | 3 rows of S (+1 of T), stdin S | sweep notice unchanged + «3 compactions in this session», `/epe-memory`, `/clear`, the repo, the step | PASS | validation/check.txt |
| AC1.2 | boundary | 2 rows of S | no session line; output byte-identical to 0.5.2's hook | PASS | validation/check.txt |
| AC1.3 | state | 3 rows then a sweep recorded after them | no «without a memory sweep» line, and «3 compactions in this session» stays | PASS | validation/check.txt |
| AC1.4 | permission | rows of another session only | nothing new; byte-identical to 0.5.2 | PASS | validation/check.txt |
| AC1.5 | negative | no `session_id`, `null`, `123`, `["S"]`, `""`, `{}`; rows with null or numeric ids | nothing new; byte-identical to 0.5.2; exit 0 | PASS | validation/check.txt |
| AC1.6 | robustness | garbage stdin; garbage lines in the log; no log; no state dir | exit 0, silent where there is nothing to say, good rows still counted | PASS | validation/check.txt |
| AC1.7 | regression | `mark` and `swept` | `mark` still writes the `session_id`; `swept` still writes `last-sweep` | PASS | validation/check.txt |
| AC1.8 | real | a real log row replicated ×3 in a scratch HOME, same real `session_id`; then a different id | «3 compactions in this session» for the first, none for the second | PASS | validation/real-pass.txt |
Not applicable: all — no screen and no browser; the cases above already cover boundary (2 rows), invalid (bad ids) and permission (another session).

### AC2 — `epe-orchestrator` closes the main session too
1. Read the paragraph «Then close the main session too» in `.agents/skills/epe-orchestrator/SKILL.md`, after step 7.
- [ ] It proposes `/epe-memory` + `/clear` at ≥ 3 compactions or from the second batch, only with no child live, and names `ORCH_DIR`.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC2.1 | happy | grep of the skill for `/clear`, the threshold, the batch rule, «no child», `ORCH_DIR`, «new session … repo» | the 6 greps succeed (check lines AC2.1-AC2.3, 4 `ok`) | PASS | validation/check.txt |
Not applicable: all — a text rule; whether a future orchestrator obeys it is not provable here.

### AC3 — The skill-list cap is on record
1. Read the section «The skill list has a cap…» in `memory/research/models-and-cost.md`.
- [ ] It has the 10k / 1 260 → 160 / 9.9k numbers, Claude Code 2.1.317, the date, n = 1, and says `name-only` does not save tokens.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC3.1 | happy | grep of the section for 12 required facts and the conclusion | «10k», «1 260», «160», «9.9k», «2.1.317» and «not save tokens» all found | PASS | validation/check.txt |
Not applicable: all — documentation.

### AC4 — Citers and release
1. Run `make checks`.
- [ ] The last line says 15 checks · 0 WRONG · 0 failed (with the launcher's `ORCH_*` variables unset; see `evidence.md`).

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC4.1 | happy | docs/memory.md, CLAUDE.md row, docstring, VERSION, harness.json, changelog.d, meta-improvement `applied`, journal; the C-23 check accepts later versions | all say 0.5.3 / the new behaviour | PASS | validation/check.txt |
| AC4.2 | regression | `make checks` | 15 checks · 1525 ok · 0 WRONG · 0 failed (revised: the review added 8 cases, so it is now 1533 ok; the 0 WRONG · 0 failed part is the criterion) | PASS | validation/checks.txt |
Not applicable: all — release bookkeeping; the suite run is the regression case.

### AC5 — The repo stays public-clean
1. Run `git diff --stat origin/main`.
- [ ] Nothing under `.agents/skills/epe-4-review/`; nothing outside the repo.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC5.1 | happy | grep of every changed file and every commit message for the private names (assembled from pieces inside the check) | 0 hits | PASS | validation/check.txt |
Not applicable: all — a negative scope: AC5.1 proves the absence.

## Assumptions to correct
- Threshold **3** is a guess from one measurement; it is one constant (`LONG_SESSION_COMPACTIONS`) in the hook.
- The line is for the agent to relay at the end of a step, not an interruption; a hook cannot speak to you directly.
- Under Cursor nothing writes the compaction rows (no PreCompact hook in its wiring), so there the line never appears.

## What this does NOT do yet, and how to report a problem
- It does not stop a session or `/clear` by itself; it asks. Nothing measures yet whether the line changes behaviour.
- The «16k tokens per request» of your report and `/context`'s 10k are not reconciled.
- A problem: a comment on the PR with the case id (`AC1.3`) and what you saw.
