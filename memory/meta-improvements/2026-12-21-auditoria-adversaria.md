---
date: 2026-12-21
status: applied
---

From Saúl Pérez: an adversarial audit of the harness run inside a project, then «me interesa que resuelvas todos los puntos encontrados» (C-35, 0.6.0)

**Why:** the audit fed payloads to the real hooks in GlobalHealth (0.5.12) instead of reading the docs. A plan gate opened by a
line the agent writes. A profile switch the agent could flip with one Write. `blocked_commands` silently dead because they were
strings. A bare `git push` on main passing, with GitHub `main` unprotected. `python -c`, `$g push`, aliases and GraphQL merges
passing. Two false positives on quoted text. `tdd-check` trusting the newest red. None of the harness gates running in CI. Rejected
as the main mechanism: more regex over shell text, because every unforeseen form is a false negative (CLAUDE.md § Known limit). The
gates now read what the agent cannot produce: a prompt the person typed, the session's starting state, git, and the server.

**Where it lives:** 0.6.0, C-35 (`changes/C-35-auditoria-adversaria/`: story, plan, contract, 263-case `check.sh` written by an
independent `tester` from the story and contract only). Projects get it with `make harness-update`, then `make install-hooks` once
per clone (pre-commit), and one «plan approved» for any plan approved before the update.

**Left open, on purpose:** S1 (dropping the merge guard: projects without a ruleset would lose their only check); S3–S5 (trimming
narrative from skills, the tester's scenario inventory, `skill-nudge`: opinions, and several checks grep current skill text; inbox
`2026-12-21-recorte-de-skills`); rulesets on GitHub (outside the repo, the person decides; doctor prints the command); a forged
ledger through the shell (deliberate, visible in the transcript); Cursor's prompt event not wired; local ref moves on main
(`memory/closed/2026-11-03-c22-merge-rule-limits.md`, now partial).
