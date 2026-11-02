- 2026-11-02 · 0.5.0 · **Two lanes a project picks, for any stack: mvp and quality** (asked by Saúl Pérez: an MVP lane that is
  almost waterfall, with a mock and a PRD and the tests added only once the MVP is approved, and a quality lane with the full
  cycle and dev → staging → main; boring technology first, BMAD-style).
  - `harness.json → track: mvp | quality`; absent, nothing changes.
  - **In mvp**, `make tdd-check` and `make validation-check` defer red before green and the six break categories. They do it
    only for a change whose story says `**Track:** mvp` (`make epe-new` stamps it), and they say so (`SKIPPED (track mvp)`,
    `deferred (track mvp)`). The session start says it too.
  - `make track` shows what each gate does in the lane. `make track-check` says what the lane still lacks (mvp: PRD with
    criteria and NFRs, a mock, a fresh design prompt; quality: an NFR budget, `tests`, `branch_flow` with its checks).
  - `make track TO=quality APPROVED_BY="<name>"` is the **MVP gate**, a person's, never delegated. It records a row in
    `product/track.md`, lists the deferred work in `product/debt.md`, and writes `branch_flow`.
  - `make design-prompt` generates the mock's prompt for Claude Artifacts, v0, Lovable, Bolt, Figma Make or Google Stitch from
    the PRD.
  - New skill `track`. `triage` asks for the lane. The PRD carries criteria under each story. `product-tech-brief` counts
    innovation tokens and checks versions at a dated source.
  - Sources: `memory/research/tracks.md`. Decision D19. Check: `changes/C-21-carriles-mvp-y-calidad/check.sh` (160 wrong on
    0.4.7, 274/274 after, review and the run against C-20's flow included).
  - The MVP keeps happy-case tests (Saúl Pérez: «MVP con pruebas de caso feliz»). A promotion's body says what a change still
    owes (`deferred (track mvp …)`).
