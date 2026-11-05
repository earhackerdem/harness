# Exploration — C-24-sesion-larga

Matrix accepted by delegation of Saúl Pérez (author), 2026-11-04.

## Criteria against what exists
| Criterion | State | Evidence |
|---|---|---|
| AC1 session count in `notify` | ❌ new | Run 2026-11-04 on a fake HOME with 3 rows of session `S`: output is only «3 compactions without a memory sweep since the last one» + transcript + `/epe-memory` hint; no session line. `.claude/hooks/memory-compaction.py:55-59` returns 0 when `pending` is empty, *before* anything else, so the session count must be computed first. Rows already carry `session_id` (`:44`, `mark`); a real log on this machine confirms non-null ids (read 2026-11-04). |
| AC2 orchestrator closes main session | ❌ new | `.agents/skills/epe-orchestrator/SKILL.md:150-153` (step 7 Report) says nothing about the main session. Risk: `ORCH_DIR` defaults into the scratchpad of the session (`SKILL.md` Concurrency section), so a `/clear` while a child is live orphans `wait`/`resume`; the text must say «only when no child is live» and name `ORCH_DIR`. |
| AC3 skill-cap finding | ❌ new | `memory/research/models-and-cost.md` has sections to line 118, none on the skill list. Numbers come from the orchestrator's measurement (Claude Code 2.1.317, 2026-11-04); the doc facts (`skillOverrides` values, 1 536-char truncation) are quoted from code.claude.com/docs/en/skills as read by the orchestrator the same day — not re-fetched here. |
| AC4 citers + release | 🟡 partial | Citers of `memory-compaction`: `CLAUDE.md:19,29`, `AGENTS.md:154` (a name list, unchanged), `Makefile:114-115` (`swept`, unchanged), `docs/memory.md:58`, `.agents/skills/epe-memory/SKILL.md:19` (reads the log; unchanged), `.cursor/hooks/session-start.py:10` and `.github/hooks/guardrails.json` and `.claude/settings.json` (they just call `notify`; no change). The hook docstring `:4` says «only if a sweep is pending» — becomes false. `changes/C-23-esfuerzo/check.sh:207-209` pins `0.5.2` and would go red on the bump → accept ≥ 0.5.2. |
| AC5 public-clean | ❌ new | no check exists; added as a grep of the diff and commit messages. |

## Constraints
- Cursor's `session-start.py` may send no `session_id`: the new line then does not appear (by design; stated in the docs). Alternative
  (rejected): derive a session from the transcript path — not in SessionStart input.
- State dir exists only if `~/.claude/projects/<slug>` does, slug from the *resolved* cwd; a fixture on macOS must use `pwd -P` or it
  passes vacuously. The check includes a positive control.
- Baseline `make checks` on the clean base: see evidence.md.

## Citer inventory (what expires with the change)
`docs/memory.md:58` · `CLAUDE.md:19` · hook docstring `:4` · `changes/C-23-esfuerzo/check.sh:207-209` · `VERSION` · `harness.json:3`.
