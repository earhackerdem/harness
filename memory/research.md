# Verified research

Facts with their source, verification date and confidence level. A fact here is cited with the authority its record
gives it, never more.

## Evaluation of the two source harnesses <a id="evaluation"></a>
- **Source:** full read of the course harness (an employer's repo: CLAUDE.md, 10 skills, 9 hooks, memoria/, 150+
  journal entries) and the Odoo harness (a client's repo: AGENTS.md, CLAUDE.md, 9 EPE skills, 12 hooks, docs/07 and
  /09, memoria/) · 2026-10-08 · **[VERIFIED]** on the files, not on their live use.

### The course harness (an employer's, content for a course; ~3 months of use, one person)
| Strength | Evidence |
|---|---|
| Most complete memory layer: `investigacion.md`, `cerrado.md`, `meta-mejoras.md`, `radar.md`, fragmented journal with a measured why | `memoria/README.md`, `memoria/bitacora/README.md` (table of reproduced conflicts) |
| Every rule carries its measurement: «3 de 13 memorias mentían» (3 of 13 memories were lying), «15 de 40 sesiones sin skill» (15 of 40 sessions without a skill), «14 de 21 findings sobre el DoD» (14 of 21 findings about the DoD), «5% de solape entre lentes» (5% overlap between lenses) | `CLAUDE.md`, `barrer-memorias`, `revisar-adversarial` |
| Concurrency hooks (session-guard with zombies, guard-git-add with snapshot) born from a real collision | `session-guard.py`, `guard-git-add.py` |
| Adversarial review / apply pair with finders per lens, validators by reproduction, loop-until-dry, idempotent traceability in the PR | `revisar-adversarial/SKILL.md`, `aplicar-feedback/SKILL.md` |
| Measured retro (`retro-transcripcion.py`) with a declared blind spot instead of «ninguno» (none) | `evaluar-sesion`, `scripts/retro-transcripcion.py` |
| `lector-frio` and `verificador-dod` agents evaluated with cases (13 of 15 defects; 1 of 3 stumbles real) | journal 2026-10-06 |

| Weakness | Evidence |
|---|---|
| A 221-line `CLAUDE.md` with the history embedded in the normative sentence; the 43.7 KB `revisar-adversarial` loaded truncated in a long session | `CLAUDE.md`, closing note in the skill |
| Claude Code only: no `AGENTS.md`, no bridges to other IDEs | absence of `AGENTS.md`, `.cursor/`, `.github/` |
| Hooks coupled to course paths (the course's module folder); «si la carpeta cambia y la regex no, el gate se apaga en silencio» (if the folder changes and the regex does not, the gate goes silent) | `guard-skill-contenido.py` |
| Edit hooks do not see writes made through Bash; measured 10 writes, 0 warnings in bypass mode | `CLAUDE.md` § limit |
| Profile without blocking levels: everything warns, nothing blocks | `perfil.py` |
| 20+ `check-*` gates and renderers: enormous value for the course, zero portability | `Makefile`, `scripts/` |

### The Odoo harness (a client's Odoo environment; ~1 week, recent design)
| Strength | Evidence |
|---|---|
| `AGENTS.md` as single source + a 40-line `CLAUDE.md` bridge; multi-IDE with canonical `.agents/skills/` and symlinks; `_harness.py` adapts payloads from Claude, VS Code, Copilot CLI and Cursor | `AGENTS.md`, `docs/09-IDES.md`, `_harness.py` |
| Per-hook profiles (`arquitecto` blocks / `desarrollador` warns) with a deterministic `gate-plan` over `.epe/activo` + `Estado: APROBADO` | `gate-plan.py`, `guard-arquitecto.py`, D4 |
| Full EPE cycle in 7 short skills (40-80 lines) with per-phase templates and a non-technical `validacion.md` for whoever approves | `.agents/skills/epe-*`, `templates/` |
| Compact, actionable house rules («cita o calla» — cite or stay silent, «verde real» — truly green, calibrated skeptical partner) | `AGENTS.md` |
| Idempotent `cliente-init`: the client's memory lives in its own repo; the environment only drops templates | D8, `cliente-init.sh` |
| `skills-check.py` and `skill_nudge.py` (suggestion by topic, once per session) | `scripts/`, hooks |

| Weakness | Evidence |
|---|---|
| Thinner memory: no `investigacion.md` or `meta-mejoras.md` in the environment nor in the client templates | `templates/memoria-README.md` |
| Odoo coupling in hooks and skills (`sh_repos/` paths, `just compile-*` recipes, nudge map, `odoo_lint`) | `gate-plan.py`, `guard-arquitecto.py`, `skill_nudge.py` |
| Hooks in Cursor and VS Code tested with payloads from the documentation, not inside the IDE | D7 «no verificado aún» (not verified yet) |
| `just` as an extra dependency (with a forwarding Makefile) | `Makefile` shim |
| Little real use yet: the measurements are inherited from the course harness, not its own | journal entries 2026-10-01 to 10-08 |

### What they share (and why it is the core of the base)
Memory in the repo with one journal file per entry and an inbox · local profile without email · session-guard +
guard-git-add · check-bitacora on Stop · guard-review-brief + `cerrado.md` · memorias-compactacion · skeptical partner ·
always a PR, merge is human · «calibra, no ritualices» (calibrate, don't ritualize).

## Hook capabilities per IDE <a id="ides"></a>
- **Fact:** Claude Code only discovers skills in `.claude/skills/` and follows symlinks; Cursor reads `.agents/skills/`
  and `AGENTS.md` and has no pre-edit event; VS Code reads `.agents/skills/` with `chat.useAgentsMdFile` and accepts
  native hooks in Claude Code's format; Antigravity reads `.agents/skills/` and `.agents/rules/`, no hooks.
- **Source:** the Odoo harness's `docs/09-IDES.md` (checked the official docs on 2026-10-07) · **[VERIFIED by third parties]**,
  not re-verified here. **Review if:** any of the four ships new hooks.

## PreCompact does not accept `additionalContext` <a id="precompact"></a>
- **Fact:** the PreCompact hook can block compaction but cannot talk to the model; `transcript_path` remains on disk
  after compacting.
- **Source:** the course harness's `.claude/hooks/memorias-compactacion.py`, tested on binary 2.1.231 on 2026-08-17 ·
  **[VERIFIED by third parties]**. **Review if:** Claude Code's hook schema changes.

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

## How OpenSpec and BMAD update their layer inside a project <a id="updates"></a>
- **Question (Saúl, 2026-10-08):** before building `make harness-update`, how do the two frameworks keep their files
  up to date in a project without clobbering the user's work?
- **OpenSpec** (`openspec update`; sources: openspec.dev/docs/cli and docs/reference/cli, `src/core/update.ts` in
  Fission-AI/OpenSpec, read 2026-10-08) · **[VERIFIED]** on the docs and the visible source:
  - Principle, verbatim: *"generated files are OpenSpec's to own — keep your own instructions elsewhere."*
  - Generated skill files carry a version stamp (`generatedBy:` line) compared with the installed CLI; command files
    have no stamp and are **content-compared**: *"edits to those files count as drift and are overwritten"*. Drift
    detection regenerates each skill and compares it to disk (BOM/CRLF normalised); an edited `SKILL.md` *"is owed
    the reason"* in the report, then overwritten. `--force` rewrites even when up to date.
  - Update is a **separate step from upgrading the CLI**: *"running `openspec update` against a stale install reports
    everything up to date"*; it checks npm for a newer CLI first.
  - User material (`openspec/specs`, `openspec/changes`, `project.md`, `config.yaml`) is never listed as touched.
    The `OPENSPEC:START`/`END` managed block in `AGENTS.md` appears in example files only; its handling is not in
    `update.ts` · **[NOT VERIFIED on primary]**.
- **BMAD v6** (sources: docs.bmad-method.org `start/install-bmad`, `customize/customize-bmad`, `customize/add-modules`,
  GitHub issue #2032 and release notes 6.7.1/6.8.0; read 2026-10-08) · **[VERIFIED]** on the docs:
  - Principle, verbatim: *"Updates do not touch your files, and you do not edit installed files."* Customisations
    live in `_bmad/custom/` (*"never touched by the installer"*, *"survive setup refreshes"*), merged at activation
    with *"highest wins"*: personal → team → shipped defaults. Installer-owned config *"are regenerated on every
    install"*; a skill's `customize.toml` schema: *"Never edit it; updates overwrite it."*
  - Update path: `bmad setup` again → checks each module's version, runs `npx skills update`, asks new config
    questions, moves `_bmad/custom/` files when a skill was renamed, offers to delete renamed/removed skills, runs
    migrations. Quick Update applies *"patches and minor stable upgrades, refuses major upgrades"*.
  - Known weakness (issue #2032): quick-update *"only copies/overwrites files — it never deletes"*: stale files persist.
  - A per-file SHA-256 manifest (`_bmad/_config/files-manifest.csv`) with `.bak` backups of modified files is
    described by DeepWiki and matches a user's upgrade report (1108/1113 hashes verified) · **[third-party, not
    verified on the official docs]**.
- **Shared pattern (the wheel not to reinvent):** (1) a hard ownership line: framework-owned files are overwritten,
  user material lives elsewhere and is never touched; (2) customisation by **side files** that override at load
  time, not by editing the owned file; (3) a version stamp and/or content comparison to detect drift, with the
  drift **reported** before overwriting; (4) update is explicit and separate from "getting the new version";
  (5) renames/removals handled explicitly (BMAD) or they rot (issue #2032).
- **What neither does that our harness needs:** neither records the update as a reviewable change in the project
  (no changelog entry, no journal); BMAD's `.bak` and OpenSpec's overwrite both lose a local fix silently unless
  someone reads the report. Our hooks are code the project may legitimately fork (a project-specific gate).

## A graphical interface for the harness: what the market already has <a id="gui"></a>
- **Question (Saúl, 2026-10-08):** a UI to see the tasks being executed, maybe let a non-dev use the harness; Jira
  only makes sense for an outsider's visibility. Research first.
- **Backlog.md** (MrLesk, MIT; README read 2026-10-08) · **[VERIFIED]**: *"every task is a plain `.md` file in your
  repo"*; `backlog browser` serves a local kanban (drag and drop, forms, *"interactive acceptance criteria editor"*,
  real-time updates, changes sync back to the markdown; listens on 127.0.0.1 only); per-task acceptance criteria and a
  project-wide Definition of Done added to every task; MCP server (`backlog mcp start`) with workflow resources for
  agents. Closest model to this harness: the repo is the source of truth, the UI is a renderer.
- **Vibe Kanban** (BloopAI, Apache-2.0; README read 2026-10-08) · **[VERIFIED]**: kanban that *runs* agents (10+:
  Claude Code, Codex, Gemini CLI, Copilot…), one workspace per task with its own branch, terminal and dev server; review
  diffs with inline comments, preview, open PRs. Tasks in its own local DB, not in the repo. README opens with
  *"Vibe Kanban is sunsetting."* A market signal: UI-over-agents products churn.
- **Conductor** (conductor.build; site and third-party guides) · **[VERIFIED on their site]**: Mac app running several
  Claude Code sessions, one worktree/branch per workspace, diffs, checks, PR path. Visual layer over what
  `claude --worktree` already does.
- **Hook-fed observability dashboards** (disler/claude-code-hooks-multi-agent-observability, simple10/agents-observe,
  hoangsonww, zpankz skill; listings read 2026-10-08) · **[third-party listings]**: all the same shape: hook scripts
  POST every PreToolUse/PostToolUse/SubagentStop event to a small server (SQLite or JSONL) that streams to a web client
  (Vue/React) with session replay and parent/subagent lanes. None reads a task model; they show tool calls.
- **Claude Code cloud sessions** (code.claude.com/docs/en/claude-code-on-the-web, read 2026-10-08) · **[VERIFIED]**:
  browser (claude.ai/code), mobile, desktop; the VM clones the GitHub repo; *"Subagents defined in your repo's
  `.claude/agents/` are picked up automatically"*; settings come from the repo's `.claude/settings.json` (so the
  harness's hooks run there); diff view with inline comments, PR creation, **session sharing** (Team visibility on
  Team/Enterprise, Public on Pro/Max; *"recipients see the latest state when they open the link"*). Pro/Max/Team plans.
  This is the official "no terminal" surface: a non-dev can start, watch and steer a session on a harness repo without
  anything built here.
- **Reading:** three different products hide under "a UI for the harness": (1) a **viewer** of the work (what Backlog.md
  renders from markdown); (2) a **live monitor** of agents (the hook dashboards); (3) a **runtime** a non-dev drives
  (Vibe Kanban, Conductor, claude.ai/code). The harness's state is already files in the repo (`changes/*/`, `tasks.md`,
  `.epe/active`, journal), so (1) is a renderer with zero new state; (2) is one hook plus a JSONL; (3) is a product
  and the market already ships it, with casualties.

## Lab 2026-10-08: the same blog increment with the harness alone and with harness + OpenSpec <a id="lab-blog"></a>
- **Setup:** two projects from `make new FLAVOR=development` in `~/projects/personal/lab/` (`blog-harness`,
  `blog-openspec` + `openspec init` 1.14.1 for claude/cursor/copilot), profile `supervised`, same prompt (blog with
  authors, posts, categories, tags, comments, likes; first increment authors + posts; stack fixed to Python stdlib:
  sqlite3, http.server, unittest; NFR budget 50 ms at 10k posts, suite < 5 s). Driven headless (`claude -p`, two
  turns per lab: plan, then "plan approved" + execute) by Claude as operator; initial commit made by the operator.
  Measured on the headless JSON, git and the test suites, 2026-10-08 · **[VERIFIED]**.

| | blog-harness | blog-openspec |
|---|---|---|
| Phase 1 (brief, tech brief, change planned) | 7.0 min · 52 turns · $2.10 | 7.3 min · 39 turns · $1.97 |
| Phase 2 (approve + execute) | 4.9 min · 20 turns · $7.71 | 7.4 min · 38 turns · $7.68 |
| Code written before approval | none | none |
| Behaviour contract | 11 AC (Given/When/Then, concrete payloads) in `story.md` | 3 delta specs, 20 requirements, 26 scenarios; `openspec validate --strict` ✓ |
| Tests · suite time | 17 · 1.4 s (3.12) / 1.7 s (3.9) | 30 · 1.6 s (3.12) / 1.65 s (3.9) |
| Red → green by git | 3 `test:` commits, 3 `feat:`; `tdd-check` ✓ | 6 `test:` commits, 5 `feat:`; `tdd-check` ✓ |
| Latency p95 at 10k posts (budget 50 ms) | 12.45 ms (list; no index on created_at) | 0.61 ms; mutation check against an impossible budget fails 5/5 |
| Honest exceptions in evidence | shutdown poll fix inside a `test:` commit | 5/26 scenarios already green before their group, listed one by one |
| Self-found defects | 500 on huge ints; stdlib HTML error pages on HEAD/malformed line | 413 before reading the body broke the connection (fixed by tests); 500 on huge offset |
| Harness friction found | Makefile not extensible; `VERSION` copied to the project | same two + bridge `plan.md` for the gate; `skills-check` red on OpenSpec's real skill folders; `guard-git-add` regex bug; implementer wrote via heredoc |

- **Reading:** both runs followed the cycle without a human watching: gate respected, pagination added with a
  measurement in both, Python 3.9+ amendment recorded as D4 revising D2 in both. Costs are the same within noise.
  OpenSpec's run produced a finer behaviour contract (26 scenarios vs 11 AC) and more tests for the same scope, and
  its validator passed; the harness-alone run was faster in execution and its plan's Interface contract was richer
  (SQL schema, HTTP table with error codes). Neither layer caused a process failure; the failures were **ours**:
  the commit-guard regex, the heredoc hole, the non-extensible Makefile, `VERSION` leaking into projects, and the
  gate needing a bridge file under OpenSpec. The OpenSpec session bridged the gate by itself and proposed the fix.
- **Not measured:** review (`/epe-4-review`) and archive (`openspec archive` vs `/epe-6-archive`), the next three
  increments, and a human in the terminal instead of a headless operator.

### Replication, 5 runs per arm (same day, 21:00–22:44) <a id="lab-blog-5x"></a>
Runner `~/projects/personal/lab/runner/` (prompt fixed: python3 on PATH, 3.9+; initial commit before phase 1), metrics
pre-registered in `collect.py`, suites re-run by the collector, not read from the reports. Raw table in
`runner/metrics-2026-10-08.json`. All 10 runs ended with `end_turn` (no usage cut) · **[VERIFIED]**.

| Metric, median (min–max) | harness (n=5) | harness + OpenSpec (n=5) |
|---|---|---|
| Fully compliant runs (no code before approval, every `feat` after a `test`, `tdd-check` ✓, suite green, evidence + validation) | **5/5** | **5/5** |
| Phase 1 cost · min · turns | $1.88 (1.70–1.94) · 6.3 · 40 | $2.05 (1.87–2.19) · 6.6 · 42 |
| Phase 2 cost · min · turns | $6.58 (6.20–7.94) · 12.4 (4.4–19.5) · 64 (31–83) | $6.37 (5.56–7.36) · 14.8 (2.3–16.1) · 58 (17–68) |
| Behaviour contract | 9 AC (9–12) | 28 scenarios (24–31) |
| Tests · suite seconds | 16 (15–27) · 1.8 | 28 (25–32) · 1.9 |
| `test:` commits (red→green cycles) | 4 (4–6) | 3 (1–5); two runs did a single red→green for everything |
| Code lines · test lines | 349 · 680 | 408 · 632 |
| `openspec validate --all --strict` | — | 2/5 pass; the 3 failures are warnings "requirement text > 500 characters" (style), structurally valid |

- **Reading.** The pilot's differences were not noise in one respect and were noise in another. **Not noise:** the
  OpenSpec arm writes a contract about three times larger (28 scenarios vs 9 AC) and nearly twice the tests (28 vs
  16), in every run, at the same cost. **Noise:** execution time and turns swing 4× within each arm (4.4–19.5 min)
  and overlap completely; cost is identical within ±$1. **Process compliance is 10/10:** the gate, the red-before-green
  by git and the delivery artifacts held in every run of both arms, headless, without a human watching.
- **One structural difference in our favour:** the harness plan's `Execution` per ticket produced 4–6 red→green
  cycles in every run; OpenSpec's `tasks.md` carries no such field, and two of five runs collapsed everything into one
  red commit and one feat commit (compliant by the letter, coarse in practice). If we lean on OpenSpec, that rule has
  to be injected into its tasks template, or the granularity is left to chance.
- **What this does not say:** nothing about review, archive, the next increments, nor about a human operator. It
  says the harness's deterministic parts hold under repetition, and that the change-layer choice decides the size of
  the behaviour contract, not the compliance.

### Control arms, 5 runs each: bare Claude Code, and OpenSpec without the harness <a id="lab-blog-controls"></a>
Same runner, same prompt instructions (the prompt itself told every arm to stop before approval, write tests first,
commit `test:` before `feat:`, leave evidence and validation), 2026-10-09 10:40–14:00; the first attempt died with the
Claude Code session at batch 4 and batches 4–5 were rerun. All 20 runs of the four arms ended with `end_turn`.
Raw: `lab/runner/metrics-2026-10-09-4arms.json` · **[VERIFIED]**.

| Median (min–max) | harness | harness + OpenSpec | bare | OpenSpec only |
|---|---|---|---|---|
| Fully compliant runs | 5/5 | 5/5 | **5/5** | **5/5** |
| Cost per run (both phases) | $8.5 | $8.4 | **$2.6** | **$2.2** |
| Minutes (both phases) | 19 | 21 | 10 | 11 |
| Turns (both phases) | 104 | 100 | 54 | 38 |
| Contract (AC or scenarios) | 9 | 28 | 15 | **36** |
| Tests | 16 | 28 | 18 | **97** (71–110) |
| `test:` commits | 4 | 3 | **10** | 6 |
| Code lines · test lines | 349 · 680 | 408 · 632 | 370 · 451 | 438 · 902 |

- **The uncomfortable reading.** For the first change of an empty repo, with perfect instructions in the prompt,
  the model complies on its own: 10/10 control runs stopped before approval, committed red before green, left
  evidence and validation, with no gate, no barrier, no skill. The harness added no compliance here because there
  was nothing to force. And it cost **about 3× the tokens and 2× the time** for the same result: reading memory,
  skills, the product layer, and the tester/implementer subagents.
- **What the layers did change.** OpenSpec's artefacts raise the size of the behaviour contract in both arms where
  they appear (28 and 36 scenarios vs 9 and 15), and OpenSpec alone produced the most tests by far (97, real test
  methods, including unit tests of internal layers), at the lowest cost. The harness arm produced the smallest
  contract (9 AC) and the fewest tests.
- **Granularity.** `bare` made the most red→green cycles (10), because the prompt said "for each ticket" and
  nothing constrained ticket size; the harness's `Execution` field gave 4–6 every time; OpenSpec arms 3–6.
- **What this experiment cannot see, and where the harness must earn its cost:** a second change on existing code
  (MODIFIED requirements, regressions), a session that starts cold and depends on `memory/`, an operator who does
  not write the ideal prompt, several people, the content flavor. Here the operator was the prompt; in real use the
  harness is what replaces that operator. The honest conclusion is: **the harness's value is not visible in a
  one-shot greenfield task with ideal instructions; it has to be measured where instructions are imperfect and
  state must survive sessions**, and its fixed cost (≈ $6 per change today) has to come down.

### After C-08/C-09: the lean harness and the OpenSpec engine, 5 runs each <a id="lab-blog-lean"></a>
Same runner and prompt, 2026-10-10 17:03–18:25, launched detached (`nohup … & disown`), all 10 runs `end_turn`.
Raw: `lab/runner/metrics-2026-10-10-6arms.json` · **[VERIFIED]**.

| Median (min–max) | harness (before) | **harness-lean (C-09)** | harness+OpenSpec (lab setup) | **openspec-engine (C-08 + C-09)** | bare | OpenSpec only |
|---|---|---|---|---|---|---|
| Fully compliant runs | 5/5 | 4/5 (see note) | 5/5 | **5/5** | 5/5 | 5/5 |
| Cost per run | $8.5 | **$4.4** | $8.4 | **$4.5** | $2.6 | $2.2 |
| Minutes | 19 | 11 | 21 | 8 | 10 | 11 |
| Turns | 104 | 62 | 100 | 62 | 54 | 38 |
| Contract (AC or scenarios) | 9 | 11 | 28 | **29** | 15 | 36 |
| Tests | 16 | 56 (17–89) | 28 | 31 | 18 | 97 |
| `test:` commits | 4 | 4 | 3 | 5 | 10 | 6 |
| `openspec validate --all --strict` | — | — | 2/5 | **5/5** | — | 1/5 |

- **Cost halved, guarantees kept.** C-09 took the harness from 3.3× bare to **1.7× bare** ($4.4 vs $2.6), with the same
  gate, `test:`-first commits, `tdd-check`, evidence and validation. The remaining premium buys memory, the product
  layer, triage and the roles above the size threshold.
- **Note on 4/5:** `harness-lean-4` committed a `single` scaffold ticket as `feat(C-01): scaffold src/blog and tests`
  before its first `test:` commit; the collector's "every feat after a test" rule flags it. By intent it is compliant
  (no behaviour in the scaffold); the label should be `chore:`. The metric is kept strict.
- **The engine arm is the best combination measured:** OpenSpec's contract (29 scenarios) and tests (31), the harness's
  process (5/5), the lowest wall time (8 min) and `validate --strict` passing in every run, because the injected
  config rule asks for short requirement texts (the lab-setup arm passed 2/5). Cost $4.5.
- **Lean tests jumped to 56 median (17–89):** with `roles: auto` the orchestrator wrote many tests itself; variance is
  high. Not a target, just observed.
- **Still not measured:** second increment on existing code, cold session on `memory/` only, content flavor.

## Permission rules and hooks for MCP tools <a id="mcp-permissions"></a>
- **Facts:** `mcp__<server>__*` in `permissions.allow` allows every tool of one MCP server (the bare `mcp__<server>` is
  listed too; unanchored globs such as `mcp__*` are skipped with a warning). Only `permissions.allow` is a documented
  location: a top-level `"allow"` key in a settings file has no documented effect. A PreToolUse hook that denies
  still blocks a tool that an allow rule permits; a hook that times out does not block. A hook `matcher` made only of
  letters, digits, `_`, `-` and `|` is an exact list of tool names (`mcp__claude-in-chrome__navigate|…`).
- **Source:** https://code.claude.com/docs/en/permissions.md (MCP section; "Extend permissions with hooks"),
  https://code.claude.com/docs/en/hooks.md (matcher patterns), https://code.claude.com/docs/en/settings.md ·
  consulted 2026-10-20 · **[VERIFIED]** on the docs. **Review if:** the permission or hook schema changes.

