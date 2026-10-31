- 2026-10-30 · 0.4.3 · **`/epe-autopilot`: one request to a reviewed PR** (asked by Saúl Pérez in odoo-harness): invoking
  it delegates the intermediate gates (exploration, "plan approved", the review gate and the fixer) and the agent writes
  "by delegation of <name>" wherever the person would have signed; one calibrated review round, archive as the last
  commit, and a report with the assumptions to veto. Merge, deploy, protected branches, `--force`, `blocked_commands` and
  deleting data are never delegated. Step 0 checks that PRs said to be merged reached the default branch (stacked PRs
  merged into their bases do not). Citers: AGENTS.md, skills README, triage, docs/epe-cycle.md, a `skill_hints` entry.
  Check: `changes/C-14-epe-autopilot/check.sh` (21 wrong on 0.4.2, 24/24 after).
