# Exploration — C-02-tester-implementer

Date: 2026-10-08 · Base branch: `main` (no commits yet) · Explored by: Claude for Saúl Pérez (author)

## 1. Input validation
| Check | Verdict |
|---|---|
| Concrete role | ✅ author of a development-flavor project |
| AC in Given/When/Then with observable Then | ✅ AC1–AC5 |
| AC imposing a technical solution | ⚠️ AC2 names the hook and the payload field; kept because the deterministic mechanism **is** the requirement (Saúl: "la barrera se puede hacer determinista") |

## 2. Coverage per criterion
| AC | What exists today | Verdict |
|---|---|---|
| AC1 | `templates/development/plan.md` has `## Tickets` with a Type column and `## Test plan`; no execution strategy, no interface contract (`.agents/skills/epe-0-new/templates/development/plan.md:24-30`). `epe-2-plan/SKILL.md` lists plan contents, nothing on who executes. | ❌ New |
| AC2 | `gate-plan.py` is the model: `_harness.read()` normalises payloads but drops `agent_type` (`.claude/hooks/_harness.py:21-40`); `_config.py` has `code`/`exempt` but no `tests`; `_profile.blocks()` decides block vs warn. Docs verified today: hooks fire inside subagents with `agent_type` in the input. | 🟡 Partial: infrastructure exists, the hook and the config key are new |
| AC3 | `evidence.md` template has an "Automated tests" table; no red-run row. No script compares test paths against a commit. `guard-commands.py` already parses git commands, not history. | ❌ New (`scripts/tdd-check.py`, Makefile target) |
| AC4 | `.claude/agents/` has `cold-reader.md` and `dod-checker.md` (frontmatter: tools, model, omitClaudeMd, maxTurns). `epe-3-execute/SKILL.md` has the per-task cycle, "3 failed attempts → stop", "final verification not delegable". `AGENTS.md:94` fixes the concurrency rule (own worktree for real parallelism). | 🟡 Partial: agent format and the stop rule exist; roles and briefs are new |
| AC5 | Content templates have no tests table; `epe-3-execute` loads `produce-content` in content. `make doctor`/`skills-check` exist. | ✅ Exists: only needs the hook to be silent without `tests`/role |

## 3. Looked useful and was not
- `disallowedTools` in the agent frontmatter: removes a whole tool, cannot restrict by path (docs, 2026-10-08).
- A `.epe/role` marker file written by the orchestrator: it would also constrain the orchestrator's own edits and
  breaks with two roles in parallel; `agent_type` (Claude) plus `HARNESS_ROLE` (env, other harnesses) covers both.
- Claude Code's `Workflow` tool: Claude-only; the skill must stay IDE-neutral, so roles are expressed as agents plus a
  git check that works everywhere.

## 4. Non-functional constraints
- NFR budget: none (`product/` does not exist in this repo). Checked: hooks keep "exit 0 on error" and Python ≥ 3.8,
  no dependencies; the git check must work on a repo with a single branch and no remote.
- 🟡 Cost: two subagents per task double the tokens; mitigated by `single` as the default for config/docs tasks and
  by the plan deciding, not the moment.
- 🟡 Cursor: no pre-edit event (`.cursor/hooks.json` only has `beforeShellExecution`), so AC2 there is `make tdd-check`
  only. Declared.

## 5. Classification and hints for the plan
**Extension** of the EPE cycle (development flavor). Hints: `tests` key in `harness.json` with `_config.is_test()`;
`_harness.read()` exposes `agent`; `guard-tests.py` mirrors `gate-plan.py`; `tdd-check.py` takes `--since <ref>` or
finds the newest `test:` commit on the branch.

No blocking questions: Saúl approved the three principles in writing (barrier, deterministic, contract for parallel).
