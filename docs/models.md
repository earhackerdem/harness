# Models: an optional profile, a Haiku agent for clicks, and what is not measured yet

The harness imposes no model. Claude Code starts on your account's default (Opus 5.5 on Pro, Max, Team, Enterprise and the API,
per https://code.claude.com/docs/en/model-config, 2026-11-02) and every agent inherits it, except the three that name their own:
`cold-reader` and `dod-checker` (`model: sonnet`) and `browser-runner` (`model: haiku`). On top of that, one command switches
**this machine** to a cheaper profile and back. Sources and dates for every claim below: `memory/research/models-and-cost.md`.

## The profile, in two commands
```bash
make model-profile MODELS=economy   # model: sonnet + advisorModel: opus in .claude/settings.local.json
make model-profile MODELS=default   # removes them again (a model you set by hand is kept and named)
make model-profile                  # shows what that file says
```
- It writes `.claude/settings.local.json`, the file that is yours in this project and ignored by git; from a worktree, the main
  checkout's, which is the one Claude Code reads there. It never touches the committed `.claude/settings.json`: a project does not
  pick your model.
- New sessions pick it up. `/status` shows which settings files loaded; `--model`, `ANTHROPIC_MODEL` and a managed setting still
  win over the file. The script warns when something set in your shell undoes the profile: `ANTHROPIC_MODEL`; any of the
  four variables that turn feature-flag fetching off, and with it the advisor (`DISABLE_TELEMETRY`, `DISABLE_GROWTHBOOK`,
  `DO_NOT_TRACK`, `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC`); `CLAUDE_CODE_DISABLE_ADVISOR_TOOL`; a third-party provider
  (`CLAUDE_CODE_USE_BEDROCK`, `_VERTEX`, `_FOUNDRY`, `_ANTHROPIC_AWS`); and `CLAUDE_CODE_SUBAGENT_MODEL_FORCE`.
- A model or advisor you set by hand in that file is never lost: `economy` refuses to replace it (exit 2) unless you pass
  `FORCE=1`, and `default` removes only the values `economy` wrote.
- `/advisor` and a `/model` choice saved as default write your **user settings** (`~/.claude/settings.json`), which the local
  file outranks: after `economy`, `/advisor off` lasts for that session only. To leave the profile, `MODELS=default`.
- Headless children (`/epe-orchestrator`) read the same file unless `ORCH_MODEL` / `ORCH_ADVISOR` say otherwise.

## What was measured (odoo-harness, 2026-11-01, n = 1 per arm)
The same client case (5 requirements, a replica instance, headless), once per configuration:

| Arm | Configuration | Cost | Tokens | Scenarios · screenshots |
|---|---|---|---|---|
| A1 | Opus everywhere (today's default) | 19.54 USD | 51.6 M | 7 · 38 |
| B1 | Sonnet + Opus advisor + Haiku forced on every subagent | 6.32 USD (−68 %) | 51.8 M | 3 · 26 |
| C1 | Opus + Haiku forced on every subagent | 9.04 USD (−54 %) | 78.5 M | 4 · 19 |

- The cost fell to a third or a half; **the tokens did not** (B1 the same as A1; C1 +52 %, while applying 12 steps against
  A1's 18). What fell is the price per token.
- **Both Haiku arms verified less** than A1 (3 and 4 scenarios against 7). B1 also changed the main model, so its drop cannot be
  put on Haiku alone; C1 kept Opus and still dropped. [OPINION] That is reason enough not to force Haiku: review, exploration
  and code need to reason, so they keep the main model.
- B1 beat C1 on cost (6.32 vs 9.04 USD) and on applied steps (19 vs 12), not on scenarios (3 vs 4) or criteria covered.
- n = 1 per arm. Agent runs vary a lot between runs: these are trends, not effect sizes.

## What nobody knows yet
- **How each model weighs against the Pro plan's limit is not known.** The limits are shared between Claude and Claude Code and no
  per-model weight is published. If the limit tracks price, the saving on Pro looks like the saving in USD; if it counted raw
  tokens, it would be zero or negative. Measure it with `/usage` on a Pro account, before and after the same change.
- **The targeted variant is not measured**: Sonnet + Opus advisor with Haiku only in `browser-runner` (not forced on every
  subagent) is a recommendation from the numbers above, not a number. odoo-harness will measure it (2-3 runs per arm) and the
  result comes back with a `make harness-update`. Until then, `economy` is an option to try, not the recommended default.

## The advisor, in the rules that matter here
- `advisorModel` in a settings file, `--advisor` for one session, or `/advisor`. The advisor must rank at or above the main model:
  for a Sonnet 5.5 main that is Fable, Opus 5 or later, or Sonnet 5.5. Haiku 4.5 can't act as an advisor at all, and Haiku 5.5
  only for mains ranked at or below it, so never for Sonnet 5.5.
- Subagents inherit the configured advisor and apply the same pairing check against their own model: a Haiku 5.5
  `browser-runner` may consult Opus too, which costs.
- On a subscription, advisor usage counts against the plan's limits (`/usage` includes it). It needs feature-flag fetching, so
  it is off under `DISABLE_TELEMETRY`, `DISABLE_GROWTHBOOK`, `DO_NOT_TRACK` or `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC`, on a
  third-party provider and in a Claude apps gateway session; `CLAUDE_CODE_DISABLE_ADVISOR_TOOL=1` turns it off too.
  Experimental, Anthropic API only.

## The clicks agent
`browser-runner` (`.claude/agents/browser-runner.md`, `model: haiku`) runs browser or Playwright steps that are already written
(a case of `validation.md`, a script under `<change>/validation/`, the exploratory attempts the main session chose) and reports
what it saw per case, with a screenshot. `guard-tests.py` lets it write only under the change's `validation/` folder (its
Bash is the edit hooks' declared limit). It gives no verdict, fixes nothing and decides no product question: the main session
looks at every screenshot and writes the result (`epe-3-execute`, `epe-5-apply`, docs/validation.md). A frontmatter `model:`
holds in every profile unless `CLAUDE_CODE_SUBAGENT_MODEL_FORCE` is on, which makes Claude Code ignore it, and a model the
main session passes on the Agent call wins over it. Whether Haiku running only written steps verifies as well as the main model
is the unmeasured part above; if it does not, the next update turns it to `inherit`.
