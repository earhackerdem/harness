# Exploration — C-19-perfil-de-modelos

Date: 2026-11-02 · Base branch: `main` (b50fd61, 0.4.7) · Explored by: Claude (Opus 5.5) for Saúl Pérez (author).
**Matrix accepted by delegation of Saúl Pérez (author), via `/epe-autopilot`.**

## 1. Input validation
| Check | Result |
|---|---|
| Story with a concrete role | ✅ a person on the Pro plan or the API |
| Every AC in Given/When/Then with concrete data | ✅ file contents, USD figures, turns and minutes taken from real transcripts |
| No imposed technical solution | ⚠️ `model: haiku` and `make model-profile` are named by the request; kept, with the risk in the story's Notes |

## 2. Coverage matrix
| AC | Coverage | Where | Missing |
|---|---|---|---|
| AC1 | ❌ New | no recipe writes a model: `grep -rn "advisorModel\|\"model\"" Makefile scripts/` → nothing; `.gitignore:4` already ignores `.claude/settings.local.json` | the script and the recipe |
| AC2 | ❌ New | the numbers live only in odoo-harness (`memory/research/modelos-y-tokens.md`, 2026-11-01); `docs/` has no page on models (`AGENTS.md:147`) | `docs/models.md`, `memory/research/models-and-cost.md` |
| AC3 | 🟡 Partial | `.claude/agents/`: cold-reader and dod-checker already `model: sonnet` (`cold-reader.md:5`, `dod-checker.md:5`), tester/implementer inherit; the browser work is done by the main session (`epe-3-execute/SKILL.md:91-104`, `epe-5-apply/SKILL.md:20-24`, `docs/validation.md:85-94`) | the agent and the three hand-offs |
| AC4 | 🟡 Partial | `epe-orchestrator/brief.md` has a delivery contract and `BLOCKED:` but no rule about ending a turn; `orchestrate.sh` passes `ORCH_MODEL` (`run_child`), nothing for the advisor | the rule, the watcher line, `ORCH_ADVISOR` |
| AC5 | 🟡 Partial | `orchestrate-progress.py` keeps only the LAST `result` (`result = ev`) after the `offset` the resume recorded | every result of the run, the last substantive one first |
| AC6 | ❌ New | the result line prints that last result's `num_turns`, `duration_ms`, `total_cost_usd` | turns and minutes summed per run, cost as a difference of the cumulative total |
| AC7 | 🟡 Partial | AGENTS.md map `:143` (agents), `:147` (docs), CLAUDE.md § Agents, Makefile help | one line each, version, changelog, meta-improvement |

## 3. Measured now (empirical before documentary)
**odoo-harness's real transcripts** (`/Users/sehnhack/projects/dicconsultores/odoo-harness/.harness/orchestrate/`, read
2026-11-02 with a throwaway python one-liner, `result` events only):

| Child | Run | Results (turns · min · `total_cost_usd` · lines of `result`) |
|---|---|---|
| F | launch | 114 · 12.0 · 6.76 · 32 (the PR report) |
| F | resume (`offset=6505449`) | 27 · 9.2 · 8.19 · 25 (the report) → 1 · 0.0 · 8.26 · 1 («El aviso es del vigilante…») → 1 · 0.1 · 8.32 · 3 |
| H | launch | 181 · 49.7 · 25.35 · 1 → 1 · 0.1 · 25.35 · 1 → 1 · 0.0 · 25.35 · 1 → 61 · 21.2 · 25.35 · 36 (the report) |
| uni-a (A0) | launch | 55 · 38.2 · 11.50 · 1 («Espero la respuesta del subagente…») → 3 · 0.2 · 11.50 → 4 · 0.7 · 11.50 → 1 · 0.0 · 11.50 («Sigo esperando el lote 2 del subagente.») |

What it proves:
- Inside one process, every `result` carries the **cumulative** `total_cost_usd` (H: four results, one number); summing them gives
  101.40 USD for a 25.35 USD run, the source of the «85 a 105 USD» range in the meta-improvement.
- `num_turns` and `duration_ms` are **per result** (F's resume: 27, then 1, then 1), so a run's turns and minutes are the sum.
- After `--resume`, the cost starts from the session's previous total: F's resumed `modelUsage` for Opus reads 17.81 M cached
  tokens, the launch's 13.47 M plus the resume's, matching the message-level sum of the whole file (17.82 M). So the run's own cost
  is `last − last before the offset` (8.32 − 6.76 = 1.56) and the child's total is the last one (8.32).
- The «last result is short» heuristic of the meta-improvement (show also the previous one) fails on F: the previous one is short
  too. The robust rule is «the last substantive result (> 3 lines and > 1 turn), then the later short ones».
- Two transcripts, Claude Code 2.1.303: a sample, not a law. The docs say so.

**Claude Code docs, read 2026-11-02** (all `https://code.claude.com/docs/en/…`):
- `advisor`: three ways (`/advisor`, `advisorModel`, `--advisor`); «an advisor must rank at or above your session's main model»;
  for a Sonnet 5.5 main the accepted advisors are Fable, Opus 5 or later and Sonnet 5.5 (Haiku is not); «Haiku 4.5 can call the
  advisor but can't act as one» (Haiku 5.5 can advise mains at or below it); «Subagents inherit the configured advisor and apply
  the same pairing check against their own model» (so a Haiku 5.5 `browser-runner` may consult Opus too); «Subscription plans:
  advisor usage counts toward your plan's usage limits»; off when `DISABLE_TELEMETRY` (feature-flag fetching) or
  `CLAUDE_CODE_DISABLE_ADVISOR_TOOL=1`; experimental, Anthropic API only.
- `settings-reference`: `advisorModel` and `model`, scope «Any file»; `--model` and `ANTHROPIC_MODEL` override `model`.
- `settings`: precedence managed > command line > project local > shared project > user; `.claude/settings.local.json` «You, in
  this one project only»; «In a worktree, it uses the file at the main checkout's root».
- `sub-agents`: `model` accepts `sonnet`, `opus`, `haiku`, `fable`, a full id or `inherit`; order: the per-invocation `model`
  parameter, then the frontmatter, then `CLAUDE_CODE_SUBAGENT_MODEL`, then the main model; «While
  `CLAUDE_CODE_SUBAGENT_MODEL_FORCE` is on, Claude Code ignores the `model` field in subagent definitions»; `tools` accepts
  `mcp__<server>__*`.
- `model-config`: `sonnet` → Sonnet 5.5, `opus` → Opus 5.5, `haiku` → Haiku 5.5 on the Anthropic API; Pro defaults to Opus 5.5;
  no per-model weight of the Pro limit is published.

## 4. Citer inventory
- `browser-runner` is new: nothing cites it. The steps it takes over are cited by `epe-3-execute/SKILL.md:91-104` (step 2b, 2d),
  `epe-5-apply/SKILL.md:20-24`, `epe-autopilot/SKILL.md:43`, `docs/validation.md:85-94`, `epe-6-archive` («exploratory pass»: still
  true, the pass still happens).
- The `RESULT:` line format is asserted by `changes/C-17-orquestador-headless/check.sh:145` («success · 4 turns · 2.1 min · 1.23
  USD») and R5 (a failed resume shows no old result): the new line keeps that prefix, so both must stay green.
- `ORCH_*` variables are listed in `orchestrate.sh`'s header and `epe-orchestrator/SKILL.md` step 3.
- AGENTS.md repo map (`:143`, `:147`, Makefile list `:139`), CLAUDE.md § Agents, `docs/epe-cycle.md:44` (orchestrator).
- Shared with C-20 and C-21 (parallel sessions): AGENTS.md, README, Makefile, `docs/epe-cycle.md`, VERSION, harness.json. One line
  each, appended in place, nothing reordered.

## 5. Alternatives weighed (and why they lost)
- **`CLAUDE_CODE_SUBAGENT_MODEL=haiku` + `_FORCE` in the profile** (the measured B1 arm): it verified less (3 scenarios vs 7) and
  puts Haiku under review and exploration, which Saúl excluded. Lost to Haiku in one agent's frontmatter.
- **`opusplan`**: Opus only in plan mode; the cycle does not run in plan mode headless. Lost to the advisor, which is what was
  measured.
- **Profile in `~/.claude/settings.json`**: every project on the machine changes. Lost to the project's local file.
- **Per-profile `browser-runner` model** (two agent files, one picked by the profile): a harness-owned file edited per machine is a
  fork (`AGENTS.md § Updating the harness`). Lost to one file, `model: haiku`, declared unmeasured.
- **Summing results with a dedupe by equal cost**: breaks when two results really differ (F). Lost to the cumulative rule
  measured above.

## 6. Constraints
- Portable: python3 ≥ 3.8 stdlib (`scripts/doctor.sh:12`), bash 3.2 for the Makefile line; no `jq`.
- Never touch the committed `.claude/settings.json` (the experiment's hooks and permissions live there).
- No real model call in the check: a fake jsonl and a fake `claude`, as C-17 does.

## 7. Classification
Development change of the harness's agentic layer (`harness.json → code` is empty, so `gate-plan` does not gate it; the cycle still
runs). One ticket per area, `single`, red committed first.
