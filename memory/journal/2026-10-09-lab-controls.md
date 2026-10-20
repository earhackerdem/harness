# 2026-10-09 — Lab: control arms (bare, OpenSpec only), 5 runs each

**Who:** Saúl Pérez (author) with Claude as headless operator.

## Intent
Saúl: test the same task in an empty folder. Two control arms added to the runner: `bare` (git init only) and
`openspec-only` (openspec init, no harness), same prompt instructions, same metrics.

## What was done
10 runs in 5 batches. The first attempt died with the Claude Code session at batch 4 (child processes stop with the
session); batches 4–5 rerun. Collector fixed to count code wherever the project put it (`blog/` at the root, not
`src/`). Results and reading in `research.md#lab-blog-controls`.

## Verification
20/20 runs across four arms `end_turn`; suites re-run by the collector: all green; compliance 20/20.

## Declared debt
- Background experiments die with the session: run long batches under `nohup`/`setsid` next time.
- The experiment measures the easy case for every layer; the second-change and cold-session tests are pending.
- Fixed cost of the harness per change (≈ 3× tokens) is now a measured problem to work on.
