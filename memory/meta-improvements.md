# Meta-improvements — proposals for the harness itself and their verdict

Rejections included: a retro that repeats the previous one's menu manufactures friction. Before proposing with
/session-retro, read this; a rejected proposal does not come back without new evidence.

| Date | Proposal | Verdict | Why | Where it lives (PR, file) |
|---|---|---|---|---|

- [2026-10-18 · Applied 0.2.0] Cosecha de GlobalHealth vía el flujo nuevo: gate de prototipo mock (epe-2-plan +
  product-discovery), make install-hooks (gate pre-push prek), entorno local de desarrollo en product-tech-brief
  (lección ADR D12), asimetría conftest declarada en epe-3-execute. Origen: memory/meta-improvements.md de
  GlobalHealth; primera corrida real de `make harness-harvest`.

- [2026-10-20 · Applied 0.3.1] From GlobalHealth (Saúl Pérez): (1) exploratory browser pass as a numbered step of
  epe-3-execute's Final verification, repeated by epe-5-apply; gate order is agent first, human after, and defects
  are fixed or escalated. It had lived in the project's inbox since 2026-10-18 and was skipped after an apply. (2)
  AGENTS.md "Harness first". (3) No hosted copies of prototypes unless asked (an artifact is bound to one account
  and its permissions). Still open: a `navigate` guard to local/dev URLs, and a SessionStart nudge when the
  template's VERSION is newer than the project's `harness_version` (GlobalHealth ran 0.2.0 for two days after 0.3.0
  and missed the prototype rule).

- [2026-10-20 · Applied 0.3.2] Archive inside the change's PR (Saúl Pérez, from GlobalHealth): /epe-6-archive was
  "after the merge" with no written why. In GlobalHealth 2 of 12 PRs were archive-only, one needed a cherry-pick and
  a rebase, and while they waited `main` had the new code with the old specs. Now the archive is the last commit of
  the same PR (end of /epe-5-apply), `.epe/active` points at the archived folder so validation fixes stay gated-open,
  and archiving after the merge remains only as a fallback.

- [2026-10-20 · Applied 0.3.2] Browser without prompts, behind a fence (Saúl Pérez, from GlobalHealth): asking the
  agent to explore in Chrome made no sense if every click or page needed his permission. He had approved the tools one
  by one in `settings.local.json`, so each new tool (`javascript_tool`, `resize_window`) asked again. Now
  `mcp__claude-in-chrome__*` is allowed in `.claude/settings.json` and `guard-browser.py` blocks navigation outside
  local/dev hosts in both profiles, because the browser is the person's real one, with their open sessions. Facts in
  `research.md#mcp-permissions`. Known limit: a link clicked on an allowed page, or `location` set from
  javascript_tool, is not seen. VS Code and Cursor have their own tool names and do not get the fence yet.

