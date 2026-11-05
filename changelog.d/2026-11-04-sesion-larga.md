- 2026-11-04 · 0.5.3 · **The long session says so** (C-24, asked by Saúl Pérez from his Claude Code usage report). Measured
  2026-11-04 in a derived project: the orchestrating main session, on Opus with 21 compactions, was 34 % of a day's spend (transcript
  111 MB against 8 MB for the next); the headless children already ran on Sonnet. `memory-compaction.py notify` now also counts the
  compactions of the *current* session (by `session_id`, swept or not) and, from `LONG_SESSION_COMPACTIONS = 3`, adds a line asking the
  agent to tell the person, when it closes the step in progress, `/epe-memory` and then `/clear` or a new session, since the state
  lives in the repo; no `session_id` or no rows of that session, nothing new; the sweep notice is unchanged. `epe-orchestrator` does the same for the main
  session when it reports a batch (≥ 3 compactions or not the first batch, with no child live). `memory/research/models-and-cost.md`
  records that the skill list fills a fixed ~10k budget: `skillOverrides: name-only` chooses which descriptions show, it does not save
  tokens (8 skills 1 260 → 160, total still ~10k). Check: `changes/C-24-sesion-larga/check.sh`.
