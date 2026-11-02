---
id: D19
date: 2026-11-02
status: accepted
---

## D19 — Two lanes a project picks: mvp (test gates deferred out loud, per change) and quality (the full cycle)
- **Status:** Accepted · 2026-11-02 · decided by: Saúl Pérez (author), «podemos tener 2 estrategias distintas … quiero que
  funcione para cualquier stack … prioriza sugerir tecnologías aburridas, similar a BMAD»; the design was decided by
  delegation under `/epe-autopilot` (C-21) and is his to veto.
- **Decision:** `harness.json → track: mvp | quality`, absent = the harness as before 0.5.0.
  - **mvp** defers two test gates: red before green (`make tdd-check`) and validation's six break categories
    (`make validation-check`). It defers them only for a change whose story says `**Track:** mvp` (`make epe-new`
    stamps it), and only while the project is mvp or that change's row in `product/debt.md` is open. Both gates say so in
    their output, and the SessionStart line says it at every start.
  - **What stays in mvp:** the plan gate, the agent-run happy case, the review and a human merge. The happy case is Saúl's own
    decision (2026-11-02, literal): «MVP con pruebas de caso feliz».
  - **quality** runs the full cycle and checks it has what it promises (`make track-check`): `tests`, an NFR budget, and
    `branch_flow` with its `checks` (C-20).
  - **The switch mvp → quality is the MVP gate**: `make track TO=quality APPROVED_BY="<name>"`. The name counts only on
    make's command line and is never written by an agent. The switch records a row in `product/track.md`, lists every mvp
    change in `product/debt.md`, and writes `branch_flow` unless the project has one or passes `NO_FLOW`.
  - quality → mvp is refused.
  - Both lanes start from a PRD with stories, Given/When/Then criteria under each one, and NFRs. The design prompt for any
    AI design tool is generated from that PRD (`make design-prompt`). `/product-tech-brief` counts innovation tokens and
    checks versions at a dated source.
- **Why:** Saúl asked for an MVP lane «evitando flujo de testing». The orchestrator's brief for C-21 added that the relaxation
  must be explicit and visible, «nunca a escondidas». An MVP whose tests are skipped silently is the failure both rule out. A key alone would hide the relaxation from the PR. A stamp per change puts it in every diff, and the debt list
  turns «we'll add tests later» into rows someone must close. BMAD (v6.12, read 2026-11-02) has no prototype lane: it sizes
  planning, not testing. Its architect's «boring technology» and «verify the current version» are taken as-is
  (`memory/research/tracks.md`).
- **Discarded:**
  - a global relaxation by key: invisible in the PR;
  - failing every mvp change at the first quality promotion: it blocks the pipeline at once instead of paying the debt per
    change;
  - a hook that blocks test edits in mvp: nothing to block, the gates are scripts;
  - one skill per lane: it would repeat the product layer;
  - letting quality → mvp through the same recipe: relaxing a quality project is a decision with its why.
- **Touches:** D10 (the PRD carries criteria under each story when a lane is set) and D11 (the tester/implementer barrier is
  unused for mvp-stamped changes until the MVP gate).
- **Change:** `changes/C-21-carriles-mvp-y-calidad/`.
