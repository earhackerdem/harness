# Exploration — C-22-orquestador-medido

Matrix accepted by delegation of Saúl Pérez (author), 2026-11-02 («Corre `/epe-autopilot` de punta a punta y sin pausas»).
Measured on `main` at fdb5874 (0.5.0), macOS, bash 3.2 at `/bin/bash`.

## Per criterion
| AC | State | Evidence |
|---|---|---|
| AC1 | ❌ new | `scripts/orchestrate.sh:49` denies `git merge *` (and `git -C * merge *`, line 55) for every branch. `.claude/hooks/guard-commands.py:32-50` has **no** `git merge` or `git pull` rule at all: the deny list is the only thing that stops a merge, and it cannot know the branch. `changes/C-17-orquestador-headless/check.sh:45` asserts `Bash(git merge *)` is printed: a citer that expires with this change. |
| AC2 | ❌ new | `orchestrate.sh:333-335` `silent_for` is `now − mtime(jsonl)`; `wait_children` (`:370`) compares it with `ORCH_STALL_S`. `resume` (`:309-312`) appends `resumed=` but the jsonl keeps its old mtime until the child writes, so a resumed child that has not written yet is «silent» since the previous run: the 36403 s and 35984 s Saúl measured. |
| AC3 | 🟡 partial | `run_child` (`:267-268`) records `branch_end` and `dirty`; `scripts/orchestrate-progress.py:157-159` warns «put it back». Nothing switches. `stop_child` (`:318-330`) records neither. `resume` (`:309`) strips `branch_end`, so it would not know where the child was. |
| AC4 | ❌ new | No recipe runs them. Measured with the right argument by hand: 12 checks, **1178 ok, 0 WRONG**, all exit 0 (C-10 11, C-11 35, C-12 9, C-13 6, C-14 24, C-15 22, C-16 38, C-17 212, C-18 144, C-19 201, C-20 202, C-21 274; C-17 35 s, C-20 33 s, total ≈ 110 s). Every check already declares its argument on a `Usage:` line: `<hooks-dir>` in C-10:2, C-12:2, C-13:3; `[<harness-root>]` in C-11:2; `<harness root>` in the rest. C-01…C-09 have no check. C-20's last line contains the word «WRONG» («0 WRONG»): count only lines that **start** with `WRONG`. |
| AC5 | ❌ new | `.agents/skills/epe-orchestrator/brief.md` § Hard constraints has no confidentiality line; AGENTS.md § Non-negotiable rules has «Nothing confidential in the repo», which the child did not apply to an inbox note. |
| AC6 | 🟡 partial | `AGENTS.md:151` lists `orchestrate` but none of C-20/C-21's recipes; `:150` has `track` but not `branch_flow`; `:152` lacks `promote` and `track`. Deferred twice: `memory/closed/2026-11-02-c20-agents-map-lines.md`, `memory/closed/2026-11-01-c17-agents-recipes-line.md` (the `orchestrate` half is done). |
| AC7 | ❌ new | `VERSION` 0.5.0. Citers of the old deny list and warning: `.agents/skills/epe-orchestrator/SKILL.md` (frontmatter «(merge, force…)», step 1 «A child in the main checkout must leave it…», step 3 «That list holds merge…», § What the guardrails do not catch, Antipatterns «a child that ends on a feature branch»), `scripts/orchestrate.sh:48` comment, `CLAUDE.md` hook table (guard-commands row), the hook's docstring. `docs/branch-flow.md:36` and `docs/epe-cycle.md:64` stay true. |

## Constraints, with alternatives
- **A deny rule cannot see the branch.** Claude Code matches `Bash(...)` globs against the command text. Alternative taken: the
  rule moves to `guard-commands`, which runs `git branch --show-current` in the command's directory and follows `cd`, `-C`,
  `checkout`/`switch` inside the same command. Rejected: a `pre-merge-commit` git hook (it is not installed in a child's
  checkout, and `--no-verify` skips it).
- **Portability.** `orchestrate.sh` must stay bash 3.2 and BSD/GNU neutral (C-17 greps for it); the run's start goes into the meta
  as `date +%s` epoch, which both have.
- **The hook fails open on errors** (CLAUDE.md): an unresolvable directory is a decision, not an error, so it blocks explicitly.

## Classification
Infrastructure, development flavor, `harness.json → code: []` (no gated paths in the mother): no tester/implementer split; one
`check.sh`, red committed before green.
