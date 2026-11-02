## C-19: an optional, measured model profile per machine, a Haiku agent for clicks only, and a child that never ends its turn waiting

**Origin:** Saúl Pérez (author), 2026-11-02, after the odoo-harness experiment of 2026-11-01
(`odoo-harness/memory/research/modelos-y-tokens.md`, meta-improvements `2026-11-01-perfil-de-modelos-medido.md` and
`2026-11-01-orchestrate-progress-tras-resume.md`): «aplica esto de tu recomendación: … un perfil opcional con Sonnet de principal
y Opus de asesor, y Haiku solo en los agentes de clics (captura, exploración de pantallas), sin forzarlo en todos. La revisión y
el código necesitan razonar. Esa variante dirigida conviene medirla antes de recomendarla. Un tropiezo que se volvió regla: la
primera corrida se cerró a medias … la sesión terminó su turno "esperando" a un subagente que ya había devuelto su trabajo, y en
modo headless eso cierra la sesión. Con la regla "no termines un turno esperando", las tres siguientes terminaron.» The other two
people who use the harness are probably on the 20 USD Pro plan.
**Triage:** change, several chained artifacts — a new script and recipe, a new agent wired into three skills, the orchestrator's
brief, skill and summarizer, docs and a research note (2026-11-02).

### Story
As a person who runs the harness on a Pro plan (or pays the API), I want to switch my machine to a cheaper model profile with one
command, have the mechanical browser clicks run on Haiku without forcing Haiku on review, exploration or code, and have a headless
child that never closes itself mid-work, so that I pay a third or half of today's cost where it was measured, know what is still
unmeasured, and read the real report and the real cost of each child.

### Acceptance criteria

**AC1 — An optional model profile, per machine.** Given a checkout whose `.claude/settings.local.json` holds
`{"permissions": {"allow": ["Bash(ls)"]}}`, When `make model-profile MODELS=economy` runs, Then that file holds `"model":
"sonnet"` and `"advisorModel": "opus"` and still the permission; When `make model-profile MODELS=default` runs, Then both keys
are gone and the permission stays (a `model` the person set by hand to `opus` is kept and named, not removed); bare `make
model-profile` prints the current `model` and `advisorModel` of that file; run from a worktree it writes the main checkout's file
(the one Claude Code reads there); `.claude/settings.json` and `harness.json` are byte-identical before and after; an unknown
value (`MODELS=cheap`) or an invalid JSON file exits 2 without writing; and it warns when `ANTHROPIC_MODEL` (overrides `model`),
`DISABLE_TELEMETRY` or `CLAUDE_CODE_DISABLE_ADVISOR_TOOL` (advisor off) or `CLAUDE_CODE_SUBAGENT_MODEL_FORCE` (agents' `model:`
ignored) are set.

**AC2 — Documented with the numbers and with what nobody knows yet.** Given `docs/models.md` and
`memory/research/models-and-cost.md`, When someone reads them, Then they find the three measured arms (Opus everywhere 19.54 USD;
Sonnet + Opus advisor + Haiku forced 6.32 USD, −68 %; Opus + Haiku forced 9.04 USD), n = 1 per arm, the same tokens (51.6 M vs
51.8 M) and that the Haiku arms verified less (7 scenarios vs 3 and 4); that how each model weighs against the Pro plan's limit is
**not known** and is measured with `/usage`; that the targeted variant (Haiku only in `browser-runner`) is **not measured yet** and
odoo-harness will bring the number back with an update; the advisor's verified rules with their URL and date (`advisorModel` /
`--advisor`, the advisor at or above the main model, no Haiku advisor for a Sonnet 5.5 main, subagents inherit it, it counts
against plan limits, off under `DISABLE_TELEMETRY`); and the agent `model:` frontmatter rule (`_FORCE` overrides it).

**AC3 — A Haiku agent for clicks, and only for clicks.** Given `.claude/agents/browser-runner.md`, When an agent reads it, Then
its frontmatter says `model: haiku`, its tools let it run a script and the browser tool but not `Edit`, and its body says it runs
steps someone already wrote (a Playwright script or the browser steps of a `validation.md` case), saves a screenshot per step and
reports what it saw per case, never a verdict, a product decision or a fix; `epe-3-execute` (the agent's run of `validation.md`
and the exploratory pass), `epe-5-apply` (the re-run) and `docs/validation.md` send that work to it while the main session still
writes the steps, looks at every screenshot and writes `Agent result`; the other four agents keep their `model:` lines, and
`.claude/settings.json` sets no `CLAUDE_CODE_SUBAGENT_MODEL*`.

**AC4 — A headless child never ends its turn waiting.** Given `.agents/skills/epe-orchestrator/brief.md` and its `SKILL.md`, When
a brief is written from them, Then it carries the rule «in headless, ending your turn with nothing pending ends the session: never
end a turn waiting; if a subagent already returned, carry on yourself; your last message is the report or BLOCKED», with the
measured A0 (1 of 5 stories, 38 min, 11.50 USD; the next three runs finished), and asks the child to launch no watcher of its own
(or to stop it before the report); and `ORCH_ADVISOR=opus` passes `--advisor opus` to the child the way `ORCH_MODEL` passes
`--model`.

**AC5 — `progress --final` shows the report, also after a `resume`.** Given a child jsonl with a launch result (a 32-line PR
report), then a `resume` whose run has three results — a 25-line report after 27 turns, a 1-line reply after 1 turn, a 3-line
reply after 1 turn —, When `orchestrate.sh progress <child> --final` runs, Then it prints the 25-line report and, after it, the two
short replies marked as later; the launch's report is not printed; and given a run whose every result is short (≤ 3 lines or 1
turn, «Sigo esperando el lote 2»), it prints the last one and warns that no result looks like a report and the child may have
ended its turn waiting.

**AC6 — The cost per run, not the sum of results.** Given one run with four results whose `total_cost_usd` is 25.35 each (turns
181, 1, 1, 61; minutes 49.7, 0.1, 0.0, 21.2), When `progress` runs, Then the result line says 244 turns, 71.0 min and 25.35 USD
(not 101.40); and given a launch result of 6.76 USD and a resumed run whose results say 8.19, 8.26 and 8.32 (the session's
cumulative cost), Then it says 1.56 USD for this run and 8.32 USD for the child in total.

**AC7 — Written where people look.** Given AGENTS.md (repo map), CLAUDE.md (Agents), the skills that hand work to the browser,
`docs/epe-cycle.md`, the Makefile help and `harness.json`, When someone looks for the model profile or the clicks agent, Then each
points to `make model-profile`, `browser-runner` or `docs/models.md`; version 0.4.8, a changelog fragment and the
meta-improvement (`applied`) are in place.

### Notes
**Revised by the review round (2026-11-02, by delegation)**, without dropping any criterion: AC1's «a hand-set model is kept»
also holds through `economy` (it now refuses to replace one unless `FORCE=1`, since `default` could not restore it), and the
warnings cover every variable that turns the advisor off (four that stop feature-flag fetching, the third-party providers);
AC3's «not `Edit`» became a gate (`guard-tests.py` lets `browser-runner` write only under `<change>/validation/`); AC5's «short»
is «≤ 3 lines and not `BLOCKED`» (a report can take one turn after a resume), and `--final` starts at the first report of the
run, so a longer later reply cannot hide it.

**Assumptions by delegation** (Saúl Pérez, author, via `/epe-autopilot`):
- `MODELS=economy|default`, not `PROFILE=`: `PROFILE` already means supervised/autonomous in `profile.env` and `make hook-test`.
  Lost: the literal `PROFILE=` of the brief's example (a second meaning for the same word).
- The profile writes `.claude/settings.local.json` (ignored by git, the main checkout's in a worktree), never the committed
  `.claude/settings.json`: optional and per machine, as asked. `default` removes a key only while it still holds the value
  `economy` wrote, so a hand-set model survives. Lost: user settings (would change every project) and an env-var profile (does not
  reach a session started from an IDE).
- `browser-runner` has `model: haiku` in every profile, not only under `economy`: frontmatter is static and a harness-owned file
  cannot change per machine. The risk the experiment showed (Haiku verified less) came from Haiku deciding whole tasks; here it
  only runs written steps and the main session judges every screenshot. Declared unmeasured; if odoo-harness's number says it
  verifies less, the next update flips it to `inherit`. Lost: `model: inherit` (no saving at all until measured) and forcing
  `CLAUDE_CODE_SUBAGENT_MODEL=haiku` (the measured arm that verified less).
- `ORCH_ADVISOR` is added because the experiment had to wrap the binary to pass `--advisor`; one line, same shape as `ORCH_MODEL`.
- The cost rule is measured on odoo-harness's real transcripts (`.harness/orchestrate/F.jsonl`, `H.jsonl`, 2026-11-01): inside one
  process every result repeats the cumulative `total_cost_usd`, and a `--resume` run starts from the session's previous total
  (its `modelUsage` includes the launch's tokens). n = 2 transcripts, one Claude Code version: said in the docs.
- Out of scope: a Haiku main model, measuring the Pro limit (needs a Pro account), the odoo-harness meta-improvements' status
  (they change when that project runs `make harness-update`).
