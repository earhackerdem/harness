- 2026-11-02 · 0.4.8 · **An optional model profile per machine, a Haiku agent for clicks only, and a headless child that never
  ends its turn waiting** (asked by Saúl Pérez after odoo-harness measured three configurations on one client case, n = 1 per
  arm: Opus everywhere 19.54 USD; Sonnet + Opus advisor + Haiku forced 6.32 USD, −68 %, same tokens, fewer scenarios verified;
  Opus + Haiku forced 9.04 USD). `make model-profile MODELS=economy|default` writes or removes `model: sonnet` +
  `advisorModel: opus` in the main checkout's `.claude/settings.local.json`, never in the committed settings; it refuses to
  replace a hand-set model without `FORCE=1` and warns about every variable that undoes it (`ANTHROPIC_MODEL`, the four that
  stop feature-flag fetching and with it the advisor, `CLAUDE_CODE_DISABLE_ADVISOR_TOOL`, third-party providers,
  `CLAUDE_CODE_SUBAGENT_MODEL_FORCE`). New agent `browser-runner` (`model: haiku`) runs written browser or Playwright steps and
  reports; `guard-tests.py` lets it write only under `<change>/validation/`; `epe-3-execute`, `epe-5-apply`, `epe-autopilot`
  and docs/validation.md hand it the clicks while the main session still judges every screenshot. Nothing
  forces Haiku on review, exploration or code. **Not measured yet:** that targeted variant, and how each model weighs against
  the Pro plan's limit (`/usage`); docs/models.md says so. The orchestrator's brief and skill carry the turn rule («never end a
  turn waiting», measured: run A0 closed with 1 of 5 stories) and «no watcher of your own»; `orchestrate.sh progress` now reads
  every result of a run — `--final` prints the run from its first report (a later reply never hides it), and warns when none
  reads like a report — and reports the run's cost (results repeat the cumulative total, so summing them gave 101 USD for a 25 USD run);
  `ORCH_ADVISOR` passes `--advisor`. Citers: AGENTS.md, CLAUDE.md, docs/epe-cycle.md, Makefile, research note
  `memory/research/models-and-cost.md`. Check: `changes/C-19-perfil-de-modelos/check.sh` (92 wrong on the red commit, 201/201
  after one review round: 12 findings fixed, 2 deferred, 1 rejected).
