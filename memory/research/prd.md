## PRD above the change: how SDD tools handle greenfield vs brownfield <a id="prd"></a>
- **Question:** should the harness ask for a PRD, optionally, before stories? And what do the SDD tools do in brownfield?
- **Verified 2026-10-08** (primary sources fetched: Spec Kit official guide, BMAD docs, Kiro docs; OpenSpec from the
  course harness's research of 2026-07-30/08-10, primary sources then) · **[VERIFIED]** on the docs, not on usage.

| Tool | Product-level doc | Brownfield stance |
|---|---|---|
| **BMAD** (docs.bmad-method.org) | Four paths by size: trivial (no BMad), one session (`bmad-build`), epic-sized (`bmad-spec` → `bmad-ticket` → build per story), project-sized (shared product/UX/technical docs, then epics). Literal: *"You need a PRD when more than one person must agree on what the product is, or more than one epic must not diverge; otherwise skip it."* and *"A short list of decisions is often enough on its own."* | `bmad-project-context` writes a short **verified** block into `AGENTS.md` (org policy, caveats, conventions that differ from defaults, observed pitfalls); excludes repo overviews and tech-stack lists. Philosophy: *"agents read code better than prose about code, and the copy goes stale"*. It **replaces** the older `bmad-document-project`, which generated documentation *"the evidence advises against"*. Audit rule: the block ends *"smaller or equal, never larger"*. |
| **GitHub Spec Kit** (github.github.com/spec-kit, existing-projects guide) | No PRD: constitution → specify → clarify → plan → tasks → analyze → implement. The spec is per feature. | *"You do not need to recreate an existing system from specifications before using Spec Kit."* *"The new `spec.md` defines the change you intend to make, not a retroactive specification of every existing behavior."* Constitution built from evidence already true in the repo (README, ADRs, CI); *don't invent standards to fill the template*. |
| **Kiro** (kiro.dev/docs/specs) | No PRD: `requirements.md` (EARS: *"WHEN a user submits a form with invalid data THE SYSTEM SHALL display validation errors next to the relevant fields"*) → `design.md` → `tasks.md`, per feature or bug fix. Quick Spec runs the three phases without gates for well-understood changes. | Specs scoped to features; conventions live in *steering* files, not in a system-wide spec. |
| **OpenSpec** (verified 2026-07-30 in the course harness) | No PRD, stories or tickets in its docs; sits downstream of a PRD. | *"You do not document your whole codebase to start. You write specs only for what you're about to change"*; specs grow one change at a time; `/opsx:onboard` is a tutorial, not a reverse-engineering step. |

- **Convergence (four for four):** nobody writes a retroactive spec of a brownfield system; the first change is bounded;
  stable conventions go to a short verified file the agent always reads (constitution / steering / AGENTS.md block). The
  PRD, where it exists (BMAD), is **optional and sized to coordination needs**, not to the project.
- **What this means for the harness:** the EPE change folder already is the Spec Kit / Kiro / OpenSpec unit. What is
  missing is (a) an **optional product layer above it** (brief → PRD → epics → stories) for greenfield or multi-epic work,
  with the BMAD rule as the trigger, and (b) a **brownfield entry** that verifies context into `AGENTS.md` and opens one
  bounded change, instead of documenting the system. Recommendation and sizing in the inbox; decision pending.
- **Secondary sources consulted, not relied on:** vendor posts on "PRDs for AI agents" (they bundle stories inside the
  PRD and treat it as the Specify step); Thoughtworks Radar places SDD in *Assess* with the caveat of long, hard-to-review
  spec files (fiched 2026-08-06 in the course harness).
- **Language of artifacts (parked):** OpenSpec makes the artifact language configurable via an instruction in
  `openspec/config.yaml` (verified 2026-07-30); the BMAD pages fetched today show no language setting (not verified either
  way). Idea for the harness in the inbox.
- **Revisit if:** BMAD, Spec Kit or Kiro add a product-level document, or the harness adopts the product layer.
