# Plan — C-19-perfil-de-modelos

Status: APPROVED
Approved: 2026-11-02, by delegation of Saúl Pérez (author), via `/epe-autopilot`: «Corre `/epe-autopilot` de punta a punta y sin
pausas».

## Goal
One command switches a machine to Sonnet + Opus advisor and back; clicks go to a Haiku agent that only runs written steps; a
headless child never ends its turn waiting, and `progress` shows its real report and its real cost per run.

## Scope / Out of scope
- In: `scripts/model-profile.py` + `make model-profile`; `.claude/agents/browser-runner.md`; `epe-3-execute`, `epe-5-apply`,
  `epe-autopilot` (one line), `docs/validation.md`; `epe-orchestrator` (SKILL.md, brief.md), `scripts/orchestrate.sh`
  (`ORCH_ADVISOR`), `scripts/orchestrate-progress.py`; `docs/models.md`, `memory/research/models-and-cost.md`; AGENTS.md map,
  CLAUDE.md § Agents, `docs/epe-cycle.md`; version 0.4.8, changelog fragment, meta-improvement, journal.
- Out: the committed `.claude/settings.json`; any `CLAUDE_CODE_SUBAGENT_MODEL*`; a Haiku main model; measuring the Pro limit;
  odoo-harness's files.

## Design
- `model-profile.py [economy|default|show] [--root DIR]`: root = the main checkout of DIR (git common dir's parent, as
  `orchestrate.sh main_root`), default cwd. File = `<root>/.claude/settings.local.json`. `economy` sets `model: "sonnet"`,
  `advisorModel: "opus"`, printing any value it replaced. `default` removes each key only while it equals the economy value;
  otherwise keeps it and names it. Other keys untouched; written with `indent=2` and a trailing newline; an empty object after
  `default` deletes nothing (the file stays as `{}`). Unknown mode or invalid JSON (or not an object): exit 2, nothing written.
  Warnings to stderr for `ANTHROPIC_MODEL`, `DISABLE_TELEMETRY`, `CLAUDE_CODE_DISABLE_ADVISOR_TOOL`,
  `CLAUDE_CODE_SUBAGENT_MODEL_FORCE` when set; `show` prints `model: …` and `advisorModel: …` (or `(unset)`).
- Makefile: `model-profile: ## …` → `python3 scripts/model-profile.py $(or $(MODELS),show)`.
- `browser-runner.md`: `model: haiku`, `tools: Read, Glob, Grep, Bash, Write, mcp__claude-in-chrome__*` (Write for its report
  and the browser tool's saved steps; no `Edit`), `maxTurns: 40`; body: input (the case rows, the script or steps, the setup's
  `Ready when:`, where to save), rules (no verdict, no fix, no product decision, stop and report on an unexpected screen), output
  (per case: what it did, what it saw, the screenshot path, console errors).
- `orchestrate-progress.py`: collect every `result` after the offset (`runs`) and the last result before it (`prior`).
  `turns = Σ num_turns`, `minutes = Σ duration_ms`, `cost_run = last.total − prior.total` when `prior` exists and is ≤, else
  `last.total`; result line `RESULT: <subtype> · <turns> turns · <min> min · <cost_run> USD` + ` this run (<last.total> USD the
  session in total)` only after a resume; denials from every result of the run. `--final`: the last result with > 3 lines and
  > 1 turn, then each later result under `--- later reply (<n> turn(s)):`; none substantive → the last one plus `⚠️ no result of
  this run looks like a report (all ≤ 3 lines or 1 turn): the child may have ended its turn waiting; resume it`.
- `orchestrate.sh`: `ORCH_ADVISOR` recorded in the meta as `advisor=` and passed as `--advisor <v>`; header and skill list it.
- `brief.md` / `SKILL.md`: the rule under Hard constraints, the watcher line; SKILL.md step 2 bullet + step 5 `--final` wording.

## Interface contract
`make model-profile [MODELS=economy|default]`; `python3 scripts/model-profile.py [mode] [--root DIR]`, exit 0 / 2. Result line
prefix unchanged (`RESULT: <subtype> · <n> turns · <m> min · <x> USD`), so C-17's check stays valid.

## Files to touch and citer inventory
| File | What changes | Who cites it |
|---|---|---|
| `scripts/model-profile.py` (new), `Makefile` | profile + recipe | AGENTS.md map, docs/models.md |
| `.claude/agents/browser-runner.md` (new) | the agent | epe-3-execute, epe-5-apply, docs/validation.md, CLAUDE.md, AGENTS.md map |
| `scripts/orchestrate-progress.py`, `scripts/orchestrate.sh` | runs, cost, `--final`, `ORCH_ADVISOR` | epe-orchestrator SKILL.md, C-17 check |
| `.agents/skills/epe-orchestrator/{SKILL,brief}.md` | the rule, the watcher, `ORCH_ADVISOR`, `--final` | — |
| `docs/models.md` (new), `memory/research/models-and-cost.md` (new) | numbers, unknowns, sources | AGENTS.md map, docs/validation.md |
| AGENTS.md, CLAUDE.md, `docs/epe-cycle.md`, VERSION, harness.json | one line each | shared with C-20/C-21 |

## Affected decisions
None contradicted. D18 (the harness pays for subagents only above a size threshold) is followed: `browser-runner` is spent only
on browser or Playwright steps already written; a case the main session checks with one command stays inline. D9 (English)
followed.

## Tickets
| ID | Type | Description | AC | Execution |
|---|---|---|---|---|
| T0 | tests | `validation.md` cases from the story (`STAGE=cases`), own `test:` commit | all | single |
| T1 | tests | `check.sh` red on 0.4.7 | all | single |
| T2 | development | `model-profile.py` + recipe | AC1 | single |
| T3 | development | progress runs/cost/final + `ORCH_ADVISOR` | AC4-AC6 | single |
| T4 | docs | agent, skills, brief, docs, research, citers, version | AC2-AC4, AC7 | single |

`single`: `harness.json → code` is empty; the red is still committed first as `test:`.

## Test plan
One check per criterion in `changes/C-19-perfil-de-modelos/check.sh <root>` (bash 3.2, temp dirs, fake jsonl, no model call):
AC1 temp git repo + worktree; AC2 grep of the two docs for each number, «not measured», «/usage» and the URLs; AC3 frontmatter and
the hand-off lines; AC4 brief/skill text and a fake `claude` recording `--advisor`; AC5/AC6 fake jsonl and meta rebuilt from the
F/H/uni-a shapes; AC7 the citers and version. Plus C-17's and C-18's checks stay green.

## Gate that closes the work
`check.sh .` all ok, C-17 and C-18 checks all ok, `make validation-check CHANGE=changes/C-19-perfil-de-modelos` ready,
`make skills-check` and `make doctor` without new failures.

## Risks
- Haiku in `browser-runner` unmeasured → declared, the main session still judges every screenshot.
- The cumulative-cost rule rests on two transcripts of one version → the fallback (`prior > last` → last alone) keeps a sane
  number if a version resets the counter.
- Shared files with C-20/C-21 → one line each, said in the PR.
