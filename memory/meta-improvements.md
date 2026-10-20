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
