## C-23: the effort level, the factor the model profile left out

**Origin:** Saúl Pérez (author), 2026-11-04, via the orchestrating session (headless child, `/epe-autopilot`): «Anteriormente
ignoramos otro factor, el esfuerzo… has pruebas… y verifica si vale la pena meter una metamejora». The tests were run in a
client-side project; the verdict was that the meta-improvement is worth it. This change implements it in the mother.
**Triage:** change — touches a script that writes the person's settings, a headless launcher, an agent definition and three docs;
needs a story with criteria and a check (2026-11-04). Harness first: done in the mother, brought to projects with
`make harness-update`.
**Track:** none (the mother has no lane).

### Story
As the person who runs Claude Code on the economy profile and launches headless children, I want the effort level to be part of the
profile, visible when I look at it and settable per child, and the clicks agent to run at the level that was measured enough, so
that a session or a child does not silently run at an effort I never chose, and the cheap profile is really cheap.

### Acceptance criteria

**AC1 — `economy` also fixes the effort, with the same protection.** Given a fake root with no `.claude/settings.local.json` and a
fake `HOME`, When `model-profile.py economy` runs, Then the file holds `model: sonnet`, `advisorModel: opus` and `effortLevel:
medium`; Given the file already holds `effortLevel: high` set by hand, Then `economy` exits 2 naming it and writes nothing, and with
`FORCE=1` it replaces it and says `default` will not restore it; Given the file holds `effortLevel: medium` (written by economy),
When `default` runs, Then the key is gone; Given it holds `effortLevel: high`, Then `default` keeps it and names it.
**And** `show` prints an `effortLevel:` line (the local file's value, or `(unset)`) and an `effort in effect:` line that names its
source, resolved only from what the script can read — `CLAUDE_CODE_EFFORT_LEVEL`, then the project's local file, then the user's
`~/.claude/settings.json`, in each the per-model level before the general one; with a user file at `high` and the local file at
`medium`, it says `medium` and the local file; with only the user file at `high`, `high` and the user file; with the variable at
`low`, `low` and the variable; with nothing, «the model's default». It says it cannot see `/effort` or `--effort` and that
`claude -p "/effort status"` is the authority. **And** `CLAUDE_CODE_EFFORT_LEVEL` set to any value makes `economy` (and `default`) warn
that it overrides every `effortLevel` and the agents' `effort:`. No network, no `claude` call.

**AC2 — `browser-runner` runs at `low`.** Given `.claude/agents/browser-runner.md`, Then its frontmatter has `effort: low` next to
`model: haiku`, and nothing that validates agent frontmatter (`lint.py`, `guard-tests.py`, `skills-check.py`, `doctor.sh`) refuses it;
the other agents' frontmatter is unchanged.

**AC3 — `orchestrate.sh` takes an effort for the child and shows the 5-hour window.** Given a fake `claude` in the PATH, When
`ORCH_EFFORT=high orchestrate.sh launch …` runs, Then the child's argv has `--effort high` and the `.meta` has `effort=high`; with
`ORCH_EFFORT` empty or unset, no `--effort`; each of `low`, `medium`, `high`, `xhigh`, `max` is accepted; any other value
(`extreme`, `HIGH`, `3`) exits 2 before a `.meta`, `.jsonl` or process exists; `resume` of a child launched with `high` runs
`--effort high` again; the header (`orchestrate.sh` with no arguments) lists `ORCH_EFFORT`. Given a transcript whose
`rate_limit_event`s carry `unifiedWindows.five_hour.utilization` 0.13 first and 0.21 last, Then `progress` prints a line
`5h window: 13% → 21%` and `wait`'s summary carries it; with no such event, no line and no error; after a `resume`, only the
events of that run count. Runs on `/bin/bash` 3.2.

**AC4 — `docs/models.md` has an effort section.** Then it holds: the precedence, from the official doc, dated; what was measured
(T1 review, T2 clicks, the full cycle, the 5-hour window), each with n and its limit, and marked **[VERIFIED]** or **[OPINION]**;
the four questions with their attribution; why `browser-runner` is at `low`; that the review's finders and validators are left at
the default (T1 showed no gain from `high` over `medium`); the sources with dates (the official doc, Thariq Shihipar's article of
2026-09-25); the `show` line in the commands section; and `memory/research/models-and-cost.md` carries the same facts.

**AC5 — `epe-orchestrator` says model and effort.** Then SKILL.md's launch step lists `ORCH_EFFORT`, says the default is `medium`
and that `high` is for when an error costs (security, data, money); `brief.md` has a line for the child's model and effort; and
`docs/models.md`'s headless line mentions `ORCH_EFFORT`.

**AC6 — Released as 0.5.2, with its record.** Then `VERSION` and `harness.json → harness_version` say `0.5.2`; `changelog.d/` and
`memory/meta-improvements/` (status `applied`) have the entry; the journal has C-23; the AGENTS.md/CLAUDE.md lines that describe
`model-profile` or the launcher variables say the new behaviour; `make checks` is green.

**AC7 — What does not enter stays out.** Then no file under `.agents/skills/epe-4-review/` changed, nothing in the diff writes
`~/.claude/`, and the diff and the commit messages have no client name (the repo is public).

### Notes
- Assumptions by delegation (Saúl Pérez, author):
  - `show`'s resolution is bounded to what a script can read. Whether a per-model level beats the general one **inside one file**,
    whether a `modelSettings` key is an alias or a full id, and `CLAUDE_CONFIG_DIR` are not stated in the part of the official page
    read on 2026-11-04 (it defers to the `modelSettings` reference). `show` assumes per-model beats general in the same file (the
    doc's «the level you saved for the model or an `effortLevel` key»), tries the model string as written, and says it is an
    estimate. The measured fact (local general beats user general and user per-model) is what the order across files rests on.
  - The doc says «a top-level `effortLevel` in your user settings file doesn't count for Opus 5.5»: `show` ignores the user's
    general level when the model it resolves is an Opus, and says so.
  - `ORCH_EFFORT` is validated lowercase only; empty means «pass nothing», like `ORCH_MODEL`, so existing checks that assert the
    argv stay green. The `medium` default lives in the skill (the orchestrator sets it), not in the script: a script default would
    hide the person's own level. A resume-time `ORCH_EFFORT` does not change the child's level (the meta's wins): one child, one level.
  - The «four questions» are Fran Salazar's guide (as summarized for Saúl); Thariq Shihipar's article (fetched 2026-11-04) gives a
    four-level rule of thumb (low/medium/high/max) and no xhigh guidance. docs/models.md attributes each to its source.
- Out of scope, by the request: anything Odoo-specific; `effort:` in the review finders/validators; `~/.claude/settings.json`.
