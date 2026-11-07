---
date: 2026-11-07
status: applied
---

From Saúl Pérez: the process architect works in Antigravity; the whole harness (skills, hooks, subagents, worktrees) must run there on equal terms (C-29, 0.5.8)

**Why:** `docs/ides.md` (2026-10-07) said Antigravity had no hooks and no agents, so the supervised profile «enforced nothing» there. Checked 2026-11-07 against antigravity.google/docs and by running `agy` 1.5.2: it has hooks (five events, deny, overwrite, context injection), subagents with `tools` and `model`, and project-level rules, skills and MCP. What it does not have is `UserPromptSubmit`; it fails closed on a hook that exits non-zero or prints non-JSON; and the hook's cwd is `.agents/`. Rejected: a second set of hooks written for Antigravity (every hook would exist twice and drift), and registering the 13 hooks one by one in `hooks.json` (one broken command blocks every tool).

**Where it lives:** 0.5.8, C-29 (`changes/C-29-antigravity-paridad/`): `.claude/hooks/antigravity.py`, `scripts/antigravity-sync.py`, `make antigravity`, `docs/ides.md`, `memory/research/antigravity-hooks-medido.md`. Projects get it with `make harness-update`, then `make antigravity`.

**Left open, on purpose:** the IDE itself (measured in its CLI; first run in the IDE is the gate), a subagent in an isolated worktree, a project `mcp_config.json`, provenance trailers (`unknown`), `guard-browser`.
