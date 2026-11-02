## C-21: two lanes a project picks — MVP (near-waterfall, tests deferred in the open) and Quality (full EPE, TDD, dev → staging → main)

**Origin:** Saúl Pérez (author), 2026-11-02, delegated to a headless session by an orchestrator: «el harness tal cual está para
Odoo podría ser útil para otros stacks, podemos tener 2 estrategias distintas: MVP: aquí hacemos casi waterfall, donde definimos un
mock pudiendo usar el Claude Artifacts y también dando un prompt para usarlo en otras herramientas IA de diseño, y generar un PRD
con US y CA además de NFR, evitando flujo de testing y añadirlo solo cuando el MVP sea aprobado; y otro donde se sigue hasta el PRD
con US, CAs y NFRs pero siguiendo el flujo del punto uno [Dev → Staging → Main, C-20], es decir considerando cuidar al máximo la
calidad del software, no solo una entrega rápida. Quiero que funcione para cualquier stack y no solo para Odoo. Eso sí, prioriza
sugerir tecnologías aburridas, similar a BMAD. Investiga lo que necesites. Creo que se resuelve con infra del harness más skills.»
**Triage:** change — several chained artifacts: a new `harness.json` key read by two gates (`tdd-check`, `validation-check`), a
switch script with a human gate, a prompt generator, a new skill and five skills that change by lane (2026-11-02). Harness first:
done in the mother, brought to projects with `make harness-update`.

### Story
As the person who starts a product with the harness (Saúl, or whoever adopts it on any stack), I want to pick per project a fast
MVP lane — discovery, a mock (a Claude Artifact or a prompt for another AI design tool), a PRD with stories, Given/When/Then
criteria and NFRs, a tech brief that suggests boring technology, then build with the test gates relaxed where everyone can see it —
or a Quality lane with the full cycle, so that a prototype ships fast without pretending to be tested, and the day a person
approves the MVP the project switches to Quality on the record, with the debt it carries listed.

### Acceptance criteria
**AC1 — The lane is a key, and the harness says what it changes.** Given `harness.json` with `"track": "mvp"`, with
`"track": "quality"`, with no `track`, and with `"track": "rapido"`, When `python3 scripts/track.py status` (and `make track`)
runs, Then it prints the lane and one row per gate with its state in that lane — red before green (`make tdd-check`): deferred
in mvp, on in quality; validation's six break categories (`make validation-check`): deferred in mvp (the happy case and the agent's
result stay required), required in quality; the branch flow (`branch_flow`, C-20): off in mvp, expected in quality; the NFR
budget: recorded in mvp, proven in quality —; with no `track` it says «no lane: everything as before 0.5.0» and exits 0; with
`rapido` it names the key and the two valid values and exits 1.

**AC2 — MVP relaxes the test gates out loud, per change.** Given a repo with `"track": "mvp"`, `"tests": ["tests/"]`, an active
change `changes/C-01-alta` whose `story.md` says `**Track:** mvp` and no `test:` commit, When `make tdd-check` runs, Then it exits
0 with a line that starts `tdd-check: SKIPPED (track mvp)` and names `product/debt.md`; the same with `"track": "quality"` exits 1
as today. Given that change's `validation.md` with only `happy` cases (each `PASS` with its evidence), When `make
validation-check` runs, Then it says «ready for the human» and lists, as `deferred (track mvp)`, the six categories of each
criterion; with `"track": "quality"` it says «NOT ready» naming them. A story with no `**Track:**` line in an mvp project is
not relaxed, and the gate says how to stamp it. `make epe-new` stamps `**Track:** mvp — …` (or `quality`) under the `Triage:`
line from `harness.json`, and nothing without a lane. The SessionStart hook prints the lane, what it relaxes and the MVP gate
command.

**AC3 — Quality asks for what it promises.** Given `"track": "quality"` with no `branch_flow`, `"tests": []`, no
`product/technical-brief.md` and a `product/prd.md` whose story US-02 has no criterion, When `make track-check` runs, Then it
exits 1 naming each of the four (and that `branch_flow` is C-20's); with `branch_flow` (and its `checks`), `tests`, an NFR
budget row and every story with a Given/When/Then criterion it exits 0; open rows of `product/debt.md` are listed as warnings,
never hidden. In mvp it asks only for the PRD with criteria and NFRs, the mock (`product/prototipos/*.html`) and the design
prompt.

**AC4 — The switch is explicit, human, and recorded.** Given `"track": "mvp"` and two changes stamped mvp, When
`make track TO=quality` runs without `APPROVED_BY` — or with `APPROVED_BY` only exported by the shell — Then it refuses (exit 1)
saying «MVP approved» is a person's gate; When `make track TO=quality APPROVED_BY="Ana López"` runs, Then `harness.json → track`
is `quality`, `branch_flow` is added (`dev`, `staging`, the default branch; no `checks`, so C-20's promote asks for them) unless
it exists or `NO_FLOW="<reason>"` is given, `product/track.md` gains the row `| <date> | mvp | quality | Ana López | <HEAD sha7> | … |`,
and `product/debt.md` lists both changes with their criteria, `open`. `TO=quality` with the lane already quality says so and
changes nothing; `TO=mvp` from quality refuses. A hand edit of `harness.json` (track `quality` while the ledger's last row says
`mvp`) makes `make track-check` fail naming the mismatch, and the SessionStart line warns.

**AC5 — The design prompt is generated from the PRD.** Given a `product/prd.md` with two epics, three stories (US-01, US-02,
US-03), their criteria `AC1`… in Given/When/Then, FR and NFR tables (one usability, one accessibility, one reliability), and a
`product/roles-permisos.md`, When `make design-prompt` runs, Then `product/design-prompt.md` holds one fenced, tool-agnostic
prompt that names every story id and every criterion verbatim, the roles, the accessibility and usability NFRs and not the
reliability one, «mock data only», a badge per actionable element with its criterion id, and that the mock does not choose the
production stack; plus a short note per tool (Claude Artifacts, v0, Lovable, Bolt, Figma Make, Google Stitch) on how to paste it;
two runs over the same PRD give the same bytes; a story with no criterion is named on stderr; no PRD exits 2; a PRD with no
stories exits 1.

**AC6 — Skills for any stack, boring technology first.** Given the new skill `track` and the skills `triage`,
`product-discovery`, `product-prd`, `product-tech-brief`, `epe-2-plan`, `epe-3-execute` and `epe-autopilot`, When an agent reads
them, Then: `track` lays out both lanes, the MVP sequence (discovery → mock as a committed HTML, offered as a Claude Artifact, and
`make design-prompt` → PRD with stories, criteria and NFRs → tech brief → build with tests deferred), the MVP gate as a person's
that no agent passes under delegation, and what the switch does; `triage` asks the lane once when a brief or PRD rung meets no
`track`, and its output gains a `Track:` line; the PRD template carries Given/When/Then criteria under each story; the tech brief
still asks the team's existing stack first, then counts innovation tokens per candidate (McKinley) and asks for versions checked
at a dated source; the plan and execute skills say what changes in mvp. No new or changed template names a language, framework
or vendor as the default (`grep -i "odoo\|django\|laravel\|rails\|react"` over them: only inside «e.g.» lists or tool notes).
`skills-check` passes and the symlink exists.

**AC7 — Written where people look, with sources.** Given AGENTS.md (skill table, map, product layer), the skills README,
`docs/tracks.md`, `docs/epe-cycle.md`, the Makefile, `_config.py`'s key list and `harness.json → skill_hints`, When someone looks
for the lanes, Then each points to `track`; the hint fires for «quiero un MVP rápido» and «¿qué carril usamos?» and stays silent for
«revisa el PR 12»; `memory/research/tracks.md` holds BMAD, «Choose Boring Technology» and the six design tools with dated primary
URLs, [VERIFIED] apart from [OPINION]; decision D19; version 0.5.0 in `VERSION` and `harness.json`; a changelog fragment and the
meta-improvement in `applied`.

### Notes — assumptions by delegation (Saúl Pérez, author)
- **The key is `harness.json → track: mvp | quality`** (the orchestrator's suggestion). Absent = today. Lost: a `strategy` key
  (same meaning, less common in BMAD-like vocabularies, which say «track»).
- **The relaxation is per change, not global**: a gate relaxes only for a change whose `story.md` says `**Track:** mvp`, and only
  while the project is mvp or that change has an open row in `product/debt.md`. So the relaxation is in the diff of every PR and
  cannot be switched on silently for a quality project by editing one key. Lost: a single global switch (simpler, invisible in
  the PR).
- **What MVP relaxes is the test gates only** (red before green, validation's break categories). The plan gate, the agent-run
  happy cases, the review and «merge is human» stay. Saúl said «evitando flujo de testing», not «without a plan».
- **«MVP approved» is never delegated**, like C-20's `ACCEPTED_BY`: `APPROVED_BY` counts only on make's command line; the agent
  never writes a name the person did not give for this approval, not even under `/epe-autopilot`.
- **The switch writes `branch_flow`** with defaults when absent (`dev`, `staging`, the default branch) and no `checks`: C-20's
  promote then refuses until the project declares its suites — that is «se añaden pruebas». `NO_FLOW="<reason>"` opts out, on the
  record. The script does not create or push branches (outward-facing): it prints the commands.
- **MVP changes stay relaxed after the switch while their debt row is open**: their history keeps passing its own gates, and the
  debt is listed at every session start and every `make track-check`. Lost: failing every MVP folder on the first quality
  promotion (stricter, but it blocks the whole pipeline at once instead of paying debt per change).
- **Quality → MVP is refused**: relaxing a quality project's gates is a decision (`memory/decisions/`) and a hand edit, not a lane
  switch.
- **The design prompt is a deterministic script, not a skill**: generated from the PRD so it never drifts from it; the skill
  decides when to run it. The Claude Artifact is a hosted copy of the committed HTML, published only if the person accepts
  (product-discovery's rule: the repo file is the source of truth).
- **The quality lane runs on C-20's flow**, merged in `main` (0.4.9, PR #14): Saúl decided one main/staging/dev flow with the best
  of Gitflow (`docs/branch-flow.md`). `track-check` and the switch use that flow's own validator (`_config.flow_problems`), and
  what the switch writes was run through `make flow` and `make promote DRY_RUN=1`.

### Notes — decisions by Saúl Pérez (author)
- **2026-11-02, literal: «MVP con pruebas de caso feliz».** The mvp lane keeps the agent-run happy case of each criterion; it defers
  red before green and the six break categories. This closes the assumption above («what MVP relaxes is the test gates only»),
  which the first report left for him to confirm.
