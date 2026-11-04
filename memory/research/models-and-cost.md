## Models, advisor and cost of a harness run (verified 2026-11-02)
For C-19 (`changes/C-19-perfil-de-modelos/`). The measurements are odoo-harness's (Saúl Pérez, 2026-11-01); the rules are
Claude Code's docs, read again on 2026-11-02.

### The experiment: three model configurations on the same client case
- **Fact:** the same brief («Universidad Ejemplo», 5 requirements, a replica Odoo 20.0 instance, headless via
  `make orchestrate`) run once per arm. A1 `--model opus` (subagents inherit Opus): **19.54 USD**, 51.6 M tokens, 85.6 min,
  7 scenarios · 38 screenshots. B1 `--model sonnet --advisor opus` + `CLAUDE_CODE_SUBAGENT_MODEL=haiku` +
  `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1`: **6.32 USD (−68 %)**, 51.8 M tokens, 75.4 min, 3 scenarios · 26 screenshots (Haiku 2.84
  USD, Sonnet 1.88, the Opus advisor 1.61 reading 324 k tokens). C1 `--model opus` + the same forced Haiku subagents: **9.04 USD
  (−54 %)**, 78.5 M tokens, 101.9 min, 4 scenarios · 19 screenshots, 12 applied steps instead of 18-19. **n = 1 per arm.**
- **Source:** `odoo-harness/memory/research/modelos-y-tokens.md` and
  `odoo-harness/memory/meta-improvements/2026-11-01-perfil-de-modelos-medido.md` (cost = `total_cost_usd` and `modelUsage` of
  the stream-json `result`, an estimate of the client, not the invoice) · consulted 2026-11-02
- **Confidence:** [VERIFIED] as measured, n = 1: a trend, not an effect size
- **Re-check if:** a second or third run per arm exists; odoo-harness measures the targeted variant (Haiku only in
  `browser-runner`), which is **not measured** yet.

### What the numbers say, and what they do not
- **Fact:** the price per token falls, the tokens do not (B1 51.8 M vs A1 51.6 M; C1 78.5 M, +52 %, the source rounds it to
  51 %, while applying 12 steps against A1's 18). Both Haiku arms verified less than A1 (B1 also changed the main model, so
  its drop is not Haiku's alone). B1 beat C1 on cost and applied steps (19 vs 12), not on scenarios (3 vs 4) or ✅ (11 vs 13).
- **[OPINION]** (the source's): Haiku needed more turns, and Opus spent more fixing what Haiku left half done. Subagent turns
  were not measured.
- **Fact:** how each model weighs against a Pro plan's limit is **not known**: the limits are shared between Claude and Claude
  Code and the help centre does not give a weight per model. If the limit tracks price, the saving on the plan is like the
  saving in USD; if it counted raw tokens, it would be zero or negative. Measured with `/usage` on a Pro account.
- **Source:** https://support.claude.com/en/articles/11145838-using-claude-code-with-your-pro-or-max-plan (as read by
  odoo-harness, 2026-11-01); https://code.claude.com/docs/en/model-config · consulted 2026-11-02 («Pro … defaults to Opus 5.5»;
  no per-model quota on the page)
- **Confidence:** [VERIFIED] that it is unknown; any guess at the weight is [OPINION]
- **Re-check if:** someone runs `/usage` before and after one change on Pro; the help centre publishes per-model weights.

### The advisor
- **Fact:** set by `/advisor`, the `advisorModel` settings key (scope «Any file») or `--advisor` for one session (it overrides
  the key). «An advisor must rank at or above your session's main model»: for a Sonnet 5.5 main the accepted advisors are Fable,
  Opus 5 or later and Sonnet 5.5. «Haiku 4.5 can call the advisor but can't act as one»; Haiku 5.5 can advise only mains ranked
  at or below it, so never a Sonnet 5.5 main. «Subagents inherit the configured advisor and apply the same pairing check against
  their own model» (a Haiku 5.5 subagent may consult Opus too). On subscription plans «advisor usage counts toward your plan's
  usage limits». It needs feature-flag fetching, which is skipped under `DISABLE_GROWTHBOOK`, `DISABLE_TELEMETRY`,
  `DO_NOT_TRACK` or `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC`, on a third-party provider (`CLAUDE_CODE_USE_BEDROCK`,
  `_VERTEX`, `_FOUNDRY`, `_ANTHROPIC_AWS`) and in a Claude apps gateway session (env-vars, § Features that need feature-flag
  fetching); `CLAUDE_CODE_DISABLE_ADVISOR_TOOL=1` disables it. `/advisor` saves to `~/.claude/settings.json`, which a local
  file outranks. Experimental, Anthropic API only (not Amazon Bedrock, Claude Platform on AWS, Google Cloud's Agent Platform or
  Microsoft Foundry).
- **Source:** https://code.claude.com/docs/en/advisor, https://code.claude.com/docs/en/settings-reference (`advisorModel`) and
  https://code.claude.com/docs/en/env-vars · consulted 2026-11-02
- **Confidence:** [VERIFIED]
- **Re-check if:** the advisor leaves «experimental»; the pairing table changes with a new model.

### Where the model comes from
- **Fact:** precedence of settings files: managed > `--settings` > `.claude/settings.local.json` > `.claude/settings.json` >
  `~/.claude/settings.json`; `--model` and `ANTHROPIC_MODEL` override the `model` key. The local file is «You, in this one
  project only»; «In a worktree, it uses the file at the main checkout's root».
- **Source:** https://code.claude.com/docs/en/settings and https://code.claude.com/docs/en/settings-reference (`model`) ·
  consulted 2026-11-02
- **Confidence:** [VERIFIED]
- **Re-check if:** the local file's location rules change (they did in v2.1.211).
- **Fact:** a subagent's model resolves as: the per-invocation `model` parameter, then its frontmatter `model:` (`sonnet`,
  `opus`, `haiku`, `fable`, a full id or `inherit`), then `CLAUDE_CODE_SUBAGENT_MODEL`, then the main model. «While
  `CLAUDE_CODE_SUBAGENT_MODEL_FORCE` is on, Claude Code ignores the `model` field in subagent definitions». `tools` accepts
  `mcp__<server>__*`. Aliases on the Anthropic API: `sonnet` → Sonnet 5.5, `opus` → Opus 5.5, `haiku` → Haiku 5.5.
- **Source:** https://code.claude.com/docs/en/sub-agents and https://code.claude.com/docs/en/model-config · consulted 2026-11-02
- **Confidence:** [VERIFIED]
- **Re-check if:** the resolution order changes again (it did before v2.1.251).

### The cost of a headless child, read from its stream-json
- **Fact:** inside one `claude -p` process every `result` event repeats the session's cumulative `total_cost_usd`, while
  `num_turns` and `duration_ms` are per result; a `--resume` run starts from the previous total (its `modelUsage` includes the
  launch's tokens). odoo-harness child H: four results of 25.35 USD each (a sum of 101.40 for a 25.35 USD run); child F: launch
  6.76, resumed run 8.19 → 8.26 → 8.32, so that run cost 1.56 and the child 8.32.
- **Source:** `odoo-harness/.harness/orchestrate/F.jsonl`, `H.jsonl`, `uni-a.jsonl` (local, ignored by git), read 2026-11-02
  with Claude Code 2.1.303
- **Confidence:** [VERIFIED] on two transcripts of one version
- **Re-check if:** a Claude Code release changes `result` events; a run's total comes out below the one before it (the
  summarizer then reports the run's own total).

## The effort level (verified 2026-11-04)
For C-23 (`changes/C-23-esfuerzo/`). Measured in odoo-harness by Saúl Pérez on 2026-11-04 (Claude Code 2.1.317); the rules are the
official doc's, read again that day.

### What was running unannounced, and how to read it
- **Fact:** the author's `~/.claude/settings.json` held `effortLevel: high` and `modelSettings` at `high` for Opus and Sonnet 5.5; the
  default of the 5.5 models is `medium`. Every headless child and every arm of the 2026-11-01 experiment ran at `high`. `economy`
  wrote only `model` and `advisorModel`. `claude -p "/effort status"` prints `Current effort level: <level> (…)` without spending
  tokens: `high` with no project setting, `medium` with `effortLevel: medium` in the project's `.claude/settings.local.json`, which
  also beat a user `modelSettings.<model>.effortLevel: high`.
- **Source:** odoo-harness `memory/research/modelos-y-tokens.md § El esfuerzo`; https://code.claude.com/docs/en/model-config
  (resolution order: `CLAUDE_CODE_EFFORT_LEVEL` > `/effort` or the picker > `--effort` > settings > model default; a
  skill's or subagent's `effort:` applies while it runs, except under the variable; a subagent on another model does not inherit
  the session's effort; `max` accepted in neither settings key; a top-level user `effortLevel` does not count for Opus 5.5) · read
  2026-11-04
- **Confidence:** [VERIFIED] for the order across files (one machine, one version); [VERIFIED] that the doc defers per-model against
  general inside one file to its `modelSettings` reference, which was not read — `model-profile.py show` assumes per-model first and
  says it is an estimate
- **Re-check if:** a Claude Code release changes the order, the settings keys or the 5.5 defaults.

### T1 and T2: does a higher effort buy anything here?
- **Fact:** T1, Sonnet reviewing a diff with 6 seeded defects and one correct decoy, read-only, **n = 2** per level: `low`, `medium`
  and `high` found 6 of 6 each time (findings 15, 12, 14; USD 0.094, 0.098, 0.105; tokens 83 k, 83 k, 125 k; 18, 21, 28 s). `high`
  flagged the decoy 2 of 2 times, `medium` 0 of 2, `low` 1 of 2. T2, `browser-runner` on Haiku, 5 read-only steps in a panel, **n =
  2** per level: `low` and `medium` 5/5 and 5/5; `low` 1.05 M tokens, 24.5 turns, 154 s, 0.030 USD; `medium` 1.38 M, 28, 235 s, 0.032
  USD (−24 % tokens, −35 % time). The screenshots were looked at.
- **Source:** odoo-harness `memory/research/modelos-y-tokens.md § El esfuerzo`, T1 and T2, 2026-11-04
- **Confidence:** [VERIFIED] as measured; [OPINION] as a rule — n = 2, one diff whose defects were all reachable, one panel. Harder
  defects or longer flows could change it.
- **Re-check if:** a diff with hard-to-reach defects is tried at `medium` and `high`; `browser-runner` starts to miss steps at `low`.

### The 5-hour window, in the transcript
- **Fact:** each `rate_limit_event` of stream-json has `rate_limit_info.unifiedWindows.five_hour.utilization`, a 0–1 fraction that
  moves about every 1 %; the account is shared, so a run's figure also holds whatever else ran meanwhile. One full EPE cycle on
  Sonnet + Opus advisor at `medium` (13 criteria, one review round, 6 suites) took the Pro window from 14 % to 55 % for 11.83 USD
  in ~47 min (n = 1; earlier Opus-`high` children on other tasks cost 16.6–25.4 USD).
- **Source:** the same research record; a stream-json transcript read 2026-11-04
- **Confidence:** [VERIFIED] for the field; the cycle's figures are one run
- **Re-check if:** the event's shape changes.

### The four questions, and the article
- **Fact:** the rule «iterating or simple → low; a hidden mistake costs → high; long, hard, critical and you are leaving → xhigh;
  the rest → medium» is from the guide the author reviewed (Fran Salazar's, Google Docs, updated 2026-10-30), not from the
  article. Thariq Shihipar's «Using Claude Code: Spending your effort» (2026-09-25) gives low / medium / high / max rules of thumb and
  none for `xhigh`.
- **Source:** https://claude.dev/blog/spending-your-effort · fetched 2026-11-04
- **Confidence:** [OPINION] — advice, not a measurement
- **Re-check if:** the article or the guide is revised.
