## Where technology choice and non-functional requirements live in SDD tools <a id="tech-nfr"></a>
- **Question (Saúl, 2026-10-08):** PRDs stay at product level, so where does the flow decide languages/frameworks (or ask
  about the existing team's stack) and where do non-functional requirements (NFRs) go?
- **Verified 2026-10-08** on primary templates/docs · **[VERIFIED]** on the docs, not on usage.

| Tool | Technology choice | NFRs |
|---|---|---|
| **Spec Kit** | `spec.md` is technology-agnostic by instruction (*"These must be technology-agnostic and measurable"* on Success Criteria; entities *"without implementation"*). The stack is decided in **`plan.md` → "Technical Context"**: literal fields `Language/Version`, `Primary Dependencies`, `Storage`, `Testing`, `Target Platform`, `Project Type`, `Performance Goals`, `Constraints`, `Scale/Scope`, each with a `NEEDS CLARIFICATION` option; plus a **Constitution Check** gate before research and after design. | No NFR section in either template; the closest are `Performance Goals`, `Constraints`, `Scale/Scope` in the plan. |
| **BMAD** | Separate **architect** role after the PRD: *"turn product requirements and UX into technical architecture that ships successfully — favoring boring technology, developer productivity, and trade-offs over verdicts"*; output `architecture.md` with ADRs (older layout also had a persistent `technical-preferences.md`; not confirmed in current version). Handoff order: brief → PRD → architecture → epics/stories. | PRD carries `FR-###` and `NFR-###`, NFRs categorised by quality attribute and prioritised (MoSCoW), feeding the architecture (third-party skill pages; pattern, not a confirmed official template). |
| **Kiro** | `design.md` per feature (architecture, sequence diagrams); conventions in steering files. | Inside `requirements.md` as EARS statements (*"WHEN … THE SYSTEM SHALL …"*), which fit NFRs when made measurable. |
| **OpenSpec** | `design.md` inside the change; `config.yaml` `context` for stack facts. | Scenarios with RFC-2119 keywords; no dedicated NFR artefact. |

- **Convergence:** the PRD stays technology-agnostic on purpose; **the stack is a separate decision after the PRD and
  before stories/plan**, made from the PRD's constraints and the team's reality; NFRs are the bridge between the two
  (Spec Kit's Technical Context, BMAD's NFR-### → architecture). Nobody asks about the existing team's stack as an
  explicit step: that is the gap Saúl noticed, and in brownfield the existing stack is the dominant constraint.
- **What exists already in the harness:** per-change `exploration.md` §4 "Non-functional constraints detected" and
  `plan.md` "Constraints addressed" (inherited from the Odoo harness's NFR catalogue). What is missing is the **product-level**
  counterpart: a technical brief that fixes stack, platform and NFR budget once, so every change inherits it.
- **Reference frame for NFRs** (not fetched today; standard): ISO/IEC 25010 quality characteristics (performance
  efficiency, reliability, security, maintainability, portability, usability, compatibility, functional suitability) and
  SEI quality-attribute scenarios (stimulus → response → measure), which make NFRs testable like acceptance criteria.
- **Revisit if:** the harness adopts the product layer (inbox) or Spec Kit/BMAD add an explicit stack-elicitation step.
