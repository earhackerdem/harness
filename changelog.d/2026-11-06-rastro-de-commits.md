- 2026-11-06 · 0.5.5 · **Provenance in the commit** (C-26, asked by Saúl Pérez after the ODD experiment: to know, when a defect shows up
  later, which flow, agent, model and effort wrote the commit). A `stamp.py` hook (SessionStart, UserPromptSubmit, PreToolUse Bash; also in
  the Copilot hooks) keeps `<git dir>/harness-stamp.json` with the model, effort, Claude Code version and entrypoint read from the session
  transcript's last assistant record, not self-reported; `stamp.py flow <name>` declares the flow (`epe-new.sh`, `epe-autopilot` and the fix
  recipe do; `orchestrate.sh` gives its child `HARNESS_FLOW=epe-autopilot`). The git `commit-msg` hook that `make install-hooks` now also
  installs turns the stamp into trailers `Harness`, `Profile`, `Flow`, `Agent`, `Model`, `Effort`; a stamp older than 6 h or none leaves only
  `Harness` and `Profile` (absent = not an agent we saw), an undeclared flow reads `unknown`, merges are left alone, a failure never blocks a
  commit. `make provenance` summarizes a branch and the PR template gets a `## Provenance` block. `make doctor` warns when the git hook is
  missing. Squash-merging drops the trailers (the PR body keeps them). Check: `changes/C-26-rastro-de-commits/check.sh`.
