# 2026-11-02 · C-21 two lanes: mvp and quality

Saúl Pérez (author) asked for two lanes a project picks, on any stack:
- an MVP lane, almost waterfall: a mock (a Claude Artifact, or a prompt for other AI design tools), a PRD with stories,
  criteria and NFRs, and tests added only once the MVP is approved;
- a quality lane: the same PRD, then the full cycle with C-20's dev → staging → main.

Boring technology first, BMAD-style. An orchestrator delegated it to this headless session under `/epe-autopilot`, alongside
C-19 and C-20.

Claude (Opus 5.5) measured before designing. On `main`, an MVP change fails `make tdd-check` (no `test:` commit) and
`make validation-check` (six ✗ per criterion). So the only way to go fast was to stop running the gates and say nothing, the
hidden relaxation the orchestrator's brief ruled out («nunca a escondidas»).

Decided by delegation, his to veto (`story.md § Notes`):
- **The relaxation is per change.** It needs a `**Track:** mvp` stamp in the story, so it shows in every PR. A project-wide key
  alone would have hidden it.
- **MVP defers only the two test gates.** The plan gate, the happy case, the review and the human merge stay.
- **The MVP gate is a person's.** It works like C-20's `ACCEPTED_BY`: the name counts only on make's command line.
- **The switch writes `branch_flow` without `checks`.** C-20's promote then asks for the suites, which is how «se añaden
  pruebas» becomes mechanical.
- **quality → mvp is refused.**

The research changed one thing. BMAD (v6.12, docs for v7) has no prototype lane: it sizes how much planning a change gets, not
how much testing. So the MVP lane keeps the PRD with criteria and defers the tests, the opposite trade. What came over from BMAD
is its architect's two rules: «boring technology» and «verify the current version on the web». From McKinley: the three
innovation tokens.

The agent's own validation pass found one real defect beyond the table. `make track` run inside a worktree wrote the main
checkout's `harness.json`, on `main`. Red 8180dce, fixed in 14782c2: the lane is read and written in the worktree that runs the
command.

The review ran one round with three finders. Of the 21 findings, 19 were confirmed and fixed, 1 deferred and 1 rejected.

The one that stung was a bypass of my own rule. `tdd-check` decided from `.epe/active`, which is gitignored, so a quality branch
could skip its red by pointing that file at an old mvp change with open debt. That relaxation never shows in a PR. Now
`tdd-check` relaxes only while the project itself is mvp, and nothing relaxes while `harness.json` and the ledger disagree.

The other telling one: D19 quoted the orchestrator's «nunca a escondidas» as Saúl's.

One slip, declared in `evidence.md`: one shell write on `validation.md`.

Result of the first delivery: 252/252 on macOS, 160 WRONG on 0.4.7.

**Merged with `main` at 0.4.9 (C-19, C-20), same day.** Saúl decided one main/staging/dev flow, with no `branch_flow.model`, and
«MVP con pruebas de caso feliz», which D19 now records. Running the switch against the real flow in a temp repo (`make flow`,
`make promote DRY_RUN=1`) found two things no merge conflict shows:
- the promotion's body said «validation.md ready» for a change that still owes its break cases, which hides the debt in the very PR
  a person reviews; it now says `deferred (track mvp …)`;
- a default branch called `dev` wrote a flow that `make flow` refuses; the switch now uses the flow's own validator and writes
  nothing.

I also corrected myself. I had reported C-10, C-12 and C-13 as failing, and repeated an inbox note saying so. They take
`.claude/hooks` as their argument, and I passed `.`. With the right argument all three pass, so the note is closed with that
correction.
