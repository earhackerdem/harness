# Validation — C-19-perfil-de-modelos

For: Saúl Pérez (author). About 10 minutes, in a terminal at the root of this branch. **The agent ran every case below before
you got this file** (`make validation-check CHANGE=changes/C-19-perfil-de-modelos` → ready); your boxes are yours.

## What changes, in one sentence
`make model-profile MODELS=economy` puts this machine on Sonnet with an Opus advisor (and `MODELS=default` takes it back), the
browser clicks of a validation go to a Haiku agent that only runs written steps, and a headless child no longer closes itself
«waiting», while `progress` shows its real report and what each run cost.

## Setup
Commands: none — the change is scripts and text; there is no system to start.
- Ready when: `python3 -V` prints 3.8 or later
- Run: `bash changes/C-19-perfil-de-modelos/check.sh .` (each case below is one or more of its lines; its output is in
  `validation/check.txt`)
- Fixture: `check.sh` builds a throwaway git repo with a worktree, a fake `claude` and fake child transcripts shaped like
  odoo-harness's F, H and A0 runs, in a temporary folder deleted on exit
- Masking: none — no real data: the transcripts are rebuilt with invented text; only counts and USD figures are quoted
- Data: «the profile» = `scripts/model-profile.py`; «the local file» = `.claude/settings.local.json` of the main checkout;
  «the summarizer» = `scripts/orchestrate-progress.py`; «a short result» = ≤ 3 lines or 1 turn

## Check steps (one per acceptance criterion)

### AC1 — An optional model profile, per machine
1. Run `make model-profile MODELS=economy`, then `make model-profile`.
- [ ] You see `model: sonnet` and `advisorModel: opus`.
2. Run `make model-profile MODELS=default`, then `make model-profile`.
- [ ] You see both `(unset)`, and `git status` shows nothing new.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC1.1 | happy | `economy` over `{"permissions": {"allow": ["Bash(ls)"]}}` | `"model": "sonnet"`, `"advisorModel": "opus"`, the permission kept | pending | validation/check.txt |
| AC1.2 | happy | `default` after AC1.1 | both keys gone, `Bash(ls)` kept | pending | validation/check.txt |
| AC1.3 | boundary | `default` with `"model": "opus"` set by hand | `model` kept and named («kept»), `advisorModel` removed | pending | validation/check.txt |
| AC1.4 | zero-many | no local file and no `.claude/` folder; `default` with no file; `economy` twice | file created with the two keys; `default` writes nothing; the second `economy` leaves it byte-identical | pending | validation/check.txt |
| AC1.5 | invalid | `MODELS=cheap`; a local file `{"model": ` (broken JSON); a file holding `[]` | exit 2, the file byte-identical | pending | validation/check.txt |
| AC1.6 | dependency | run from a worktree of the repo | the main checkout's `.claude/settings.local.json` written, none in the worktree | pending | validation/check.txt |
| AC1.7 | permission | `.claude/settings.json` and `harness.json` before and after `economy` + `default` | byte-identical; `git status --porcelain` empty | pending | validation/check.txt |
| AC1.8 | dependency | `ANTHROPIC_MODEL=opus`, `DISABLE_TELEMETRY=1`, `CLAUDE_CODE_DISABLE_ADVISOR_TOOL=1`, `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` set | one `warning:` line naming each of the four variables | pending | validation/check.txt |
| AC1.9 | happy | bare `make model-profile` after `economy` | prints `model: sonnet` and `advisorModel: opus` | pending | validation/check.txt |
| AC1.10 | permission | `economy` with `.claude/` not writable (found trying to break it beyond the table) | exit 2 with a message, no `Traceback`, the file byte-identical | pending | validation/check.txt |
Not applicable: interruption — one read and one write of a small file, and running it again gives the same file (AC1.4).

### AC2 — Documented with the numbers and with what nobody knows yet
1. Open `docs/models.md`.
- [ ] You see the three arms with 19.54, 6.32 and 9.04 USD, «n = 1», and a paragraph that says what is NOT measured.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC2.1 | happy | grep `docs/models.md` and the research note for `19.54`, `6.32`, `9.04`, `−68 %`, `n = 1`, `51.6 M`, `51.8 M`, `/usage` | each of the eight strings present in both files | pending | validation/check.txt |
| AC2.2 | boundary | grep for the unmeasured: «not measured» next to `browser-runner`, the Pro limit «not known» | both sentences present in `docs/models.md` | pending | validation/check.txt |
| AC2.3 | dependency | grep for each source URL (`/docs/en/advisor`, `/sub-agents`, `/settings-reference`, `/model-config`) with `2026-11-02` | each of the four URLs and `2026-11-02` present in the research note | pending | validation/check.txt |
| AC2.4 | invalid | grep the docs for a claim the sources contradict: «Haiku can't be an advisor» without the 4.5/5.5 nuance | absent; the Sonnet 5.5 pairing (Fable, Opus 5 or later, Sonnet 5.5) present | pending | validation/check.txt |
Not applicable: zero-many — two fixed documents; interruption — nothing runs; permission — public text in the repo.

### AC3 — A Haiku agent for clicks, and only for clicks
1. Open `.claude/agents/browser-runner.md`.
- [ ] You see `model: haiku` in its header and a rule that it never gives a verdict.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC3.1 | happy | read the frontmatter | `name: browser-runner`, `model: haiku`, `tools` with `Bash` and `mcp__claude-in-chrome__*` | pending | validation/check.txt |
| AC3.2 | permission | the `tools` line | no `Edit`, no `Agent` | pending | validation/check.txt |
| AC3.3 | invalid | grep the body for what it must not do | «verdict», «fix» and «product» each named as not its job | pending | validation/check.txt |
| AC3.4 | dependency | grep `epe-3-execute`, `epe-5-apply`, `docs/validation.md` | each names `browser-runner`, and the first says the main session looks at every screenshot and writes `Agent result` | pending | validation/check.txt |
| AC3.5 | boundary | the other four agents' `model:` lines and `.claude/settings.json` | cold-reader and dod-checker `model: sonnet`, tester and implementer without `model:`; no `CLAUDE_CODE_SUBAGENT_MODEL` in settings.json | pending | validation/check.txt |
| AC3.6 | zero-many | grep the review, explore and plan skills | none of `epe-1-explore`, `epe-2-plan`, `epe-4-review` names `browser-runner` | pending | validation/check.txt |
Not applicable: interruption — a static agent definition; what happens mid-run is its body's «stop and report» rule (AC3.3).

### AC4 — A headless child never ends its turn waiting
1. Open `.agents/skills/epe-orchestrator/brief.md`.
- [ ] You see the rule «never end a turn waiting» under the hard constraints.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC4.1 | happy | grep `brief.md` and `SKILL.md` | «never end a turn waiting», «carry on yourself», «BLOCKED» in both | pending | validation/check.txt |
| AC4.2 | boundary | grep for the measured A0 | «1 of 5», «38 min», «11.50» in `SKILL.md` | pending | validation/check.txt |
| AC4.3 | interruption | grep the brief for its own watchers | «no watcher of your own» and «stop it before» present | pending | validation/check.txt |
| AC4.4 | dependency | `ORCH_ADVISOR=opus` launch with a fake `claude` | its args carry `--advisor` followed by `opus`; without the variable, no `--advisor` | pending | validation/check.txt |
Not applicable: invalid — text and one flag passed through verbatim; zero-many — one brief per child; permission — the child's
deny list is C-17's, unchanged (its check stays green).

### AC5 — `progress --final` shows the report, also after a `resume`
1. Nothing to open: the agent ran it on rebuilt transcripts (see `validation/check.txt`, lines «AC5»).
- [ ] You agree that a child's real report is the long one, not the reply to a late notification.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC5.1 | happy | F-shaped: launch report (32 lines), resume with 25-line report, then 1-line and 3-line replies | `--final` prints the 25-line report, then both replies under «later reply» | pending | validation/check.txt |
| AC5.2 | boundary | the same file: the launch's report text | absent from `--final` after the resume | pending | validation/check.txt |
| AC5.3 | zero-many | A0-shaped: every result short («Sigo esperando el lote 2 del subagente.») | prints it and warns «may have ended its turn waiting» | pending | validation/check.txt |
| AC5.4 | invalid | a resume run with no result yet (still running); a result with an empty `result` | no old report printed; no crash, exit 0 | pending | validation/check.txt |
| AC5.5 | interruption | a resume that failed (no result event, rc 1) | no old report, «ended without a result» (C-17 R5 still green) | pending | validation/check.txt |
Not applicable: permission — a reader of local files; dependency — python3's standard library only.

### AC6 — The cost per run, not the sum of results
1. Nothing to open: same as AC5.
- [ ] You see, in `validation/check.txt`, 25.35 USD for the H-shaped run, not 101.40.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC6.1 | happy | H-shaped: four results, 25.35 USD each, turns 181/1/1/61, minutes 49.7/0.1/0.0/21.2 | `244 turns · 71.0 min · 25.35 USD`, no `101.40` | pending | validation/check.txt |
| AC6.2 | happy | F-shaped resume: launch 6.76, run 8.19 → 8.26 → 8.32 | `1.56 USD this run` and `8.32 USD the session in total` | pending | validation/check.txt |
| AC6.3 | boundary | one run with one result (C-17's sample) | `success · 4 turns · 2.1 min · 1.23 USD`, no «this run» suffix | pending | validation/check.txt |
| AC6.4 | invalid | a resumed run whose total is LOWER than the launch's (a version that resets the counter) | `2.00 USD this run`, never a negative cost | pending | validation/check.txt |
| AC6.5 | zero-many | denials in two results of the same run | two `denied:` lines | pending | validation/check.txt |
Not applicable: interruption — AC5.5 covers a run cut short; permission — a reader of local files; dependency — stdlib only.

### AC7 — Written where people look
1. Run `make` and look for `model-profile`.
- [ ] You see the recipe with its one-line help.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC7.1 | happy | grep AGENTS.md, CLAUDE.md, `docs/epe-cycle.md`, `make help` | `model-profile`, `browser-runner`, `docs/models.md` named where each belongs | pending | validation/check.txt |
| AC7.2 | boundary | `VERSION`, `harness.json → harness_version` | both `0.4.8` | pending | validation/check.txt |
| AC7.3 | dependency | changelog fragment and meta-improvement | `changelog.d/2026-11-02-model-profile.md` exists; the meta-improvement says `status: applied` | pending | validation/check.txt |
| AC7.4 | invalid | `make skills-check` and C-17's and C-18's checks | `skills-check` exit 0; both checks print no `WRONG` | pending | validation/check.txt |
Not applicable: zero-many — one line per file; interruption — nothing runs; permission — public text and a version string.

## What it does NOT do yet
- It does not know how each model weighs against the Pro plan's limit: measure it with `/usage` on a Pro account.
- The targeted variant (Haiku only in `browser-runner`) is not measured: odoo-harness measures it and brings the number back.
- It does not pick the profile for you: nothing changes until someone runs `make model-profile MODELS=economy`.

## Assumptions to correct (by delegation)
- `MODELS=` and not `PROFILE=`, because `PROFILE` already means supervised/autonomous.
- `browser-runner` is Haiku in every profile, declared unmeasured; if it verifies less, it becomes `inherit`.
