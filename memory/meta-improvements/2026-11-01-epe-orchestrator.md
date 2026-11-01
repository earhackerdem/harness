---
date: 2026-11-01
status: applied
---

From odoo-harness (Saúl Pérez): the main session orchestrates headless children, and no wait goes without a heartbeat

**Why:** the main session's context fills up when it does every request itself. Saúl Pérez asked (2026-11-01) for «una Skill de
autonomía con modo headless … tú serías el orquestador de orquestadores». The same day the main session did it by hand: a brief
per request, `claude -p` in the background, two children in parallel (54 min / 257 turns / 21.76 USD and 45 min / 253 turns /
22.62 USD, PRs #37 and #36), a few thousand tokens per child in the main session. What went wrong by hand became rules here: an
untrusted folder ignores the project's allow list (bypass plus a deny list instead), a worktree lacks what git ignores, a child
left the main checkout on its branch, two children touched one file, an archive took two commits. Mid-cycle Saúl added the second
half: «¿hay forma de exigir que cuando espere respuestas valide cada 15 minutos …?», after ~3 hours of a session waiting on suites
launched with `&` in a foreground command. A rule that gets skipped is fixed with a gate: the script's waits are capped at 15
min, and `guard-commands` refuses the `&`/`nohup` wait.

**Where it lives:** 0.4.6, `.agents/skills/epe-orchestrator/` (SKILL.md, brief.md), `scripts/orchestrate.sh`,
`scripts/orchestrate-progress.py`, `.claude/hooks/guard-commands.py` (`unwatched_wait`), `.claude/hooks/_profile.py`,
`changes/C-17-orquestador-headless/`, AGENTS.md, CLAUDE.md, skills README, epe-autopilot, docs/epe-cycle.md, Makefile,
`harness.json → skill_hints`. In odoo-harness, `make harness-update` brings it; its `scripts/delegar.sh` (narrower, acceptEdits)
can then go.
