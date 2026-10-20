# Harness decisions (lightweight ADR)

States: Accepted · Revised · Proposed · Discarded. Nothing is deleted; when something changes it is marked Revised with
a date and linked to the new one. Order: from most structural to most tactical.

## D1 — One personal mother template and three projects generated from it
- **Status:** Revised · 2026-10-08 (same day; see D8: the branded development copy is retired and this repo becomes the publishable harness) · decided by: Saúl Pérez (author)
- **Decision:** `~/projects/personal/harness/` is the mother template (personal, earhackerdem@gmail.com) and generates
  three projects with `make new`: a development-flavor copy to be published under an employer's brand (retired by
  D8), `~/projects/personal/marca-earhackerdem/` (content, personal) and `~/projects/personal/curso-procesos-devs/`
  (content, personal).
- **Why:** `~/projects` already separates repos by owner (employers, clients, personal) and the git remotes confirm
  it. Saúl asked that only the development harness carry the employer's brand; the other two are personal and not
  tied to it. The course is declared personal; if a client becomes its owner, it moves to that client's folder.
- **Discarded alternatives:** a single repo with all four (mixes identities and owners); putting the course in a
  client's folder (contradicts what was asked today).

## D2 — Synthesis of two production harnesses, domain-free
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez
- **Decision:** the base takes from **the Odoo harness** (a client's) the multi-IDE architecture (`AGENTS.md` as single source,
  canonical `.agents/skills/` with symlinks, `_harness.py` payload adapter, per-hook profiles, `gate-plan` with
  `.epe/active`, EPE skills 0-6 with templates) and from **the course harness** (an employer's) the full memory layer
  (`research.md`, `closed.md`, `meta-improvements.md`, fragmented journal), the concurrency hooks, the adversarial
  review / apply pair, `session-retro` with a deterministic extractor, `barrer-memorias` (its memory sweep) and the
  `cold-reader` and `dod-checker` agents. Everything specific to Odoo or to the course stays out; whatever varied per
  project moves to `harness.json`.
- **Why:** the evaluation of both is in [`research.md`](research.md#evaluation). What the two have in common is what
  survived two different domains; what lives in only one was brought over if its why had been measured.

## D3 — Per-project configuration in `harness.json`, generic hooks
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez
- **Decision:** the hooks carry no domain paths or commands: they read `harness.json` (`code`, `exempt`,
  `protected_branches`, `blocked_commands`, `skill_hints`, `changes_dir`, `flavor`). JSON rather than TOML because Python
  3.9 (the system one on macOS) does not ship `tomllib`.
- **Why:** in the Odoo harness `gate-plan` looked for `sh_repos/`, `guard-arquitecto` blocked `just compile-*` recipes and
  `skill_nudge` carried the Odoo map; in the course harness `guard-skill-contenido` carried the course's folder. Each one goes
  silent when the tree is restructured. A downloadable harness cannot depend on that.

## D4 — `supervised` / `autonomous` profiles
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez
- **Decision:** `PROFILE=supervised` blocks, `PROFILE=autonomous` warns, no profile means supervised. The names
  describe the session's mode, not the person or their level.
- **Why:** the Odoo harness uses `arquitecto/desarrollador` (a type of person; Saúl rejected `junior/senior` on
  2026-10-02 because «hasta dónde llega cada dev es tema humano» — "how far each dev goes is a human matter"). For a
  generic harness, the type of person changes per project; the mode does not. A project may rename them in its
  `AGENTS.md`, but the hooks only distinguish two values.

## D5 — `make`, not `just`
- **Status:** Accepted · 2026-10-08 · requested by: Saúl Pérez («prefiero make, salvo razones reales para just» — "I prefer make, unless there are real reasons for just")
- **Decision:** the whole command surface is a `Makefile` with an auto-generated `make help`; arguments go as
  variables (`make epe-new SLUG=…`).
- **Why:** `just` has better argument syntax, but it forces whoever downloads the harness to install one more tool;
  `make` is on any mac or linux and is what the course harness already uses. The only real argument for `just` (named
  positional arguments) does not pay for the dependency. The Odoo harness stays on `just` and is not touched.

## D6 — What is left out on purpose
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez
- **Decision:** neither `guard-skill-contenido` nor `guard-worktree-contenido` (course harness) come in, nor `odoo_lint`
  (Odoo harness), nor the course's 20+ `check-*` gates.
- **Why:** `guard-skill-contenido` overlaps with `gate-plan` (two warnings on the first edit) and at the source it is
  measured that it does not see what Bash writes; `guard-worktree-contenido` answers to a specific window topology; the
  `check-*` gates belong to the course content. `lint.py` replaces `odoo_lint` with the generic part (py_compile, json,
  xml, bash -n).

## D7 — The branded development copy is generated from here and, for now, the base is the upstream
- **Status:** Discarded · 2026-10-08 (D8 removes the problem: there is a single repo) · proposed by: Saúl Pérez
- **Decision:** generic changes are born in the mother template and copied to the branded copy; what is specific to
  publication (README in the brand's tone, license, examples) lives only there.
- **Pending:** decide whether, once public, the branded copy becomes the upstream and the base a thin personal fork.
  See `inbox.md`.

## D8 — The publishable harness is this repo, under the personal earhackerdem brand; the branded copy is retired
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez («cambio de opinión, me sirve más a mí para mi marca personal el harness» — "I changed my mind, the harness is more useful to me for my personal brand")
- **Decision:** there is no employer-branded harness. This repo (`~/projects/personal/harness`) is at once the mother template for
  Saúl's projects and **the harness that gets published** as a brand-authority piece for earhackerdem, with development
  and content flavors and the `make new` generator. The branded copy (generated today, 0 commits, 0 remotes) is deleted;
  its decisions D2-D3 (what it is and is not; domain-free) are absorbed here.
- **Why:** with all four projects personal, keeping a separate development-flavor copy only duplicated maintenance
  (that was D7's problem). Whoever wants development only runs `make new FLAVOR=development`.
- **What it is / what it is not:** a downloadable base with memory in the repo, an EPE cycle with a human gate,
  deterministic profiles and hooks, multi-IDE, domain-free (stack specifics go in `harness.json` and in each project's
  skills). It is not an SDD framework (it combines with OpenSpec or whatever the team uses) and carries no employer or
  client material.
- **Pending:** publication language (see `inbox.md`) and, with Saúl's explicit authorization, the GitHub repo name and
  license.
- **Update 2026-10-20:** Saúl Pérez authorized the repo: `earhackerdem/harness`, private for now. Still pending: the
  license and the switch to public.

## D9 — The harness is written in English, including identifiers
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez ("lo prefiero en inglés aun si mi audiencia es en español" — "I prefer it in English even if my audience is Spanish-speaking")
- **Decision:** the whole repo is in English: prose, paths (`memory/`, `changes/`, `story.md`…), `harness.json` keys, skill and agent names, profile variables (`PROFILE=supervised|autonomous`), Makefile targets, hook messages and markers (`Status: APPROVED`, `NO-CLOSED:`). The two content projects generated earlier (marca-earhackerdem, curso-procesos-devs) keep their prose in Spanish on top of the English structure: their audience is Spanish-speaking; the harness's audience is global.
- **Why:** the harness is a brand-authority piece for an audience Saúl does not control, and the ecosystem it competes in (agentskills.io, Anthropic skills, OpenSpec) is in English. Half-translated products with Spanish identifiers look unfinished. Two parallel languages were rejected: every change would be duplicated and one copy would end up lying.
- **Cost accepted:** ~88 files translated in one pass; terminology fixed in a glossary; Spanish keeps living only in generated projects' memory and content.

## D10 — An optional product layer above the change folders, and a brownfield entry that verifies instead of documenting
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez ("procede", after the research in `research.md#prd` and `#tech-nfr`)
- **Decision:** `product/` (never gated) with three optional artefacts in order: `brief.md` (one page), `prd.md` only
  under BMAD's rule (*"more than one person must agree on what the product is, or more than one epic must not
  diverge"*), and `technical-brief.md`, which asks **first** whether a team exists and what stack it already uses (an
  existing stack wins), proposes candidate stacks only otherwise, and fixes a measurable **NFR budget** (ISO 25010 plus
  operational categories) that `/epe-1-explore` §4 inherits; stack choices land as ADRs. Brownfield enters with
  `/codebase-context`: a short verified block between `<!-- harness:context -->` markers in `AGENTS.md`, never a
  retroactive spec, then one bounded change. `make adopt` brings the harness into an existing repo without replacing
  files; `docs/brownfield.md` covers monorepo (one harness, `code` lists the packages) and multirepo (adopt per repo,
  one product layer in the owning or hub repo). The README opens with two paste-ready prompts (greenfield, brownfield).
- **Why:** four SDD tools converge on "no retroactive spec, bounded first change, conventions in a short verified
  file" and the only one with a PRD (BMAD) makes it optional and sized to coordination; none asks about the existing
  team's stack, which Saúl identified as the gap between a technology-agnostic PRD and the first plan.
- **Discarded:** a mandatory brief or PRD gate (contradicts "calibrate, don't ritualize"); a generated
  `architecture.md` or codebase documentation (BMAD retired its own: *"agents read code better than prose about code"*).
- **Change:** `changes/C-01-product-layer/` (first EPE change of the harness on itself).

## D11 — Tests and implementation by different agents, with a barrier the hooks enforce and git verifies
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez (author) ("procede", after clarifying the three principles: the barrier, deterministic enforcement, parallel only with a written contract)
- **Decision:** in the development flavor the plan decides, per ticket, how it is executed: `single`, `test→impl`
  (default for code with a test) or `parallel` (only with a filled **Interface contract** and disjoint files, each role
  in its own worktree). `test→impl` runs a `tester` agent (criteria + contract → failing tests, committed as
  `test(<slug>): red for ACn`) and then an `implementer` agent (makes them pass without touching them). The barrier is
  role × path: `guard-tests.py` blocks (supervised) or warns (autonomous) an implementer on `harness.json → tests`
  paths and a tester on other `code`, using the subagent's `agent_type` or `HARNESS_ROLE`; `make tdd-check` verifies by
  git that a `test:` commit exists and the test paths have no diff since. The orchestrator re-runs red and green
  itself and never edits tests to pass them; a wrong test goes back to the tester.
- **Why:** OpenSpec and our `/epe-3-execute` left subagent use to chance. Two agents only pay off through the
  information barrier (tests from criteria, not from code; no passing by weakening), and a barrier in prose gets
  skipped, so it is a hook plus a git check. Parallel without a contract produces tests against an interface nobody
  built.
- **Discarded:** a `.epe/role` marker (constrains the orchestrator too, breaks with two roles in parallel);
  `disallowedTools` per path (does not exist: it removes whole tools); Claude's `Workflow` tool (Claude-only, the rule
  must hold in every IDE). Content flavor untouched: its pair is writer and `cold-reader`.
- **Cost accepted:** two subagents per task double the tokens; `single` is the default for config and docs, and the
  decision lives in the approved plan, not in the moment.
- **Change:** `changes/C-02-tester-implementer/`.

## D12 — One `/triage` skill applies the calibration ladder; it suggests itself only without an active change
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez (author) ("procede")
- **Decision:** a single skill, `triage`, reads one request and answers in one message: rung (nothing · change · brief ·
  PRD · codebase-context, or a route to review/memory/retro), reason with the signal seen, next command, execution hint
  (development). It does no work and writes no files; the verdict is recorded by `/epe-0-new` in the story's `Triage:`
  line. The `skill-nudge` hook gains `only_without_active` so the hint fires on new-work prompts only when `.epe/active`
  is absent. Lower rung wins; "nothing" is legitimate.
- **Why:** the ladder in `AGENTS.md` depended on the agent remembering it at the one moment it tends to be skipped (a
  new request, no change open). Saúl asked for skills that evaluate the request; one skill instead of two because "go
  straight to EPE?" and "needs a PRD?" are rungs of the same ladder and two readings can disagree.
- **Discarded:** two skills; a blocking gate (would fire on every question; the gate stays `gate-plan`).
- **Change:** `changes/C-03-triage/`.

## D13 — The harness layer inside a project is a vendored dependency: manifest, version, explicit update, forks as a listed state
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez (author) ("procede", after the OpenSpec/BMAD research in `research.md#updates`)
- **Decision:** `make new` and `make adopt` write `.agents/harness-manifest.json` (version, mode, sha256 and source per
  file the harness placed and that equalled the source) and `harness.json → harness_version`. `make harness-update
  SRC=<template>` runs the template's `scripts/harness-sync.py`: content-compares every owned file, overwrites the
  untouched ones, adds new ones, removes retired ones, keeps and lists forks (local edit, upstream unchanged) and
  conflicts (both changed; exit 1 until resolved), preserves the `harness:context` block of `AGENTS.md`, never touches
  memory, changes, product, harness.json, README, code or files adopt skipped. `FORCE=1` overwrites forks with a
  `.harness-bak`. Rule for projects: owned files are not edited in place; improvements go upstream via
  meta-improvements. The template carries `VERSION` and `CHANGELOG.md`.
- **Why:** Saúl wants to keep improving the harness without disturbing products built on it. Splitting `changes/` would
  not do it: the separation is by file ownership, and what was missing was the update path. OpenSpec and BMAD both draw
  the same ownership line and both overwrite or `.bak` local edits; neither keeps a fork as a first-class state nor
  records the update as a reviewable change. A project that forks a hook does it on purpose and should see it listed
  every time.
- **Discarded:** a second `changes/` folder; version-only freshness (OpenSpec documents the failure); git subtree or
  submodule for the layer (IDEs need plain files at fixed paths); running the project's old copy of the updater.
- **Change:** `changes/C-04-harness-update/`.

## D14 — The board is a renderer of `changes/`, never a second task system
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez (author) ("procede" to tier 1 of the GUI proposal in `research.md#gui`)
- **Decision:** `make board` renders every change folder as a kanban (terminal markdown and one self-contained HTML in
  the git-ignored `.harness/`), with the column decided by which files exist and whether the plan is approved and the
  tasks ticked. No status field, no database, no network; `make board-serve` binds 127.0.0.1. A non-dev gets visibility
  from the file or the table; Jira is not integrated.
- **Why:** of the three things the market calls "a UI for agents", the viewer is the only one whose state the harness
  already has; the live monitor is deferred until the board is used; the runtime a non-dev drives already exists
  (claude.ai/code, with churn among third-party kanbans: Vibe Kanban sunsetting). Backlog.md's pattern (repo is truth,
  UI renders) is what is taken; its task model is not (it would be a second system next to `changes/`).
- **Discarded:** editing from the board; a JS framework or CDN; adopting Backlog.md wholesale.
- **Change:** `changes/C-05-board/`.

## D15 — `AGENTS.md` is the single source; `CLAUDE.md` imports it with `@AGENTS.md`
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez (author) ("ok sigamos tu recomendación")
- **Decision:** `CLAUDE.md` starts with `@AGENTS.md` and keeps only what is specific to Claude Code. In adopt mode the
  appended blocks carry the same chain: `CLAUDE.md` → `@AGENTS.md` → `@docs/harness/AGENTS.md`. Not a symlink, not the
  reverse, not deleting `CLAUDE.md`.
- **Why (verified 2026-10-08, code.claude.com/docs/en/memory):** Claude Code reads `AGENTS.md` natively only from
  v2.1.277 and only when no `CLAUDE.md`, `.claude/CLAUDE.md` or `CLAUDE.local.md` exists in the directory or above; with a
  `CLAUDE.md` present it reads only that file, and a `CLAUDE.md` that imports `AGENTS.md` loads both. Our previous
  `CLAUDE.md` said "read AGENTS.md first" in prose, so the single source was loaded only if Claude chose to. The other
  IDEs read `AGENTS.md` directly; a vendor-named file as the source would make them read a symlink.
- **Discarded:** symlink `CLAUDE.md → AGENTS.md` (equivalent for Claude, moves the Claude-only notes to `.claude/rules/`,
  needs symlinks on Windows); deleting `CLAUDE.md` (silent failure on older versions and with any `CLAUDE.local.md`).
- **Change:** `changes/C-06-claude-imports-agents/`.

## D16 — What the blog lab taught goes into the template: parse commands, close the shell hole, verify granularity, keep template files in the template
- **Status:** Accepted · 2026-10-09 · decided by: Saúl Pérez (author) ("procede")
- **Decision:** `guard-git-add` parses (shlex, heredocs dropped, `-C`/`cd` honoured, flags read only before `-m`/`-F`
  values) instead of grepping; inside a tester/implementer role `guard-commands` stops shell writes into `code`/`tests`
  and the agents are told to use Edit/Write only; `make tdd-check` requires one `test:` commit per `test→impl` group of
  the active `tasks.md`; the plan gate reads `harness.json → plan_file`; `skills-check` reports foreign real skill
  folders as information; the Makefile ends with `-include project.mk` (project-owned); `make new` no longer copies
  `VERSION` nor the template's `CHANGELOG.md`.
- **Why:** each item is a measured defect from the lab (`research.md#lab-blog`…): four false positives of the commit
  guard, one heredoc that crossed the barrier unseen, two runs that collapsed every test into one red, a bridge
  `plan.md` per OpenSpec change, a red `skills-check` on a supported setup, two orphan files in every generated project,
  and two sessions that could not add `make test`.
- **Not decided here:** the OpenSpec engine and the fixed cost per change (≈ 3× tokens vs bare), both in the inbox.
- **Change:** `changes/C-07-lab-fixes/`.

## D17 — `engine: openspec` puts the change layer on OpenSpec; the harness rules travel through its forked schema
- **Status:** Accepted · 2026-10-10 · decided by: Saúl Pérez (author) ("haz las primeras 2")
- **Decision:** `harness.json → engine` (`epe` default, `openspec`). `make engine-openspec` runs a pinned `openspec init`,
  forks `spec-driven` as `harness-epe` with the harness's `design.md` (Status gate, Interface contract, one test per
  scenario) and `tasks.md` (Execution per group) templates plus injected instructions, and appends rules and
  operations guidance to `openspec/config.yaml`. `make epe-new` → `openspec new change`; `.epe/active` points into
  `openspec/changes/`; the gate reads `design.md` (`plan_file`); board, doctor and tdd-check understand the layout;
  archive is `openspec archive` then the harness steps. The forked schema and config are project-owned.
- **Why:** the lab (5+5+5+5 runs): OpenSpec raises the behaviour contract ~3× and the tests ~2× at the same cost; the
  harness keeps what OpenSpec lacks (gate, barrier, memory, roles, product layer); two OpenSpec runs collapsed all
  tests into one red, so Execution and one-red-per-group travel inside OpenSpec's own instruction surface and are
  verified by `tdd-check`. Building our own validate/status/archive (C-07's first draft) would duplicate a known tool.
- **Discarded:** replacing the harness with OpenSpec (no memory, gate, roles, content); two skill sets per engine (the
  trap of two parallel copies); exploration as an OpenSpec DAG artifact (kept as a harness file for now).
- **Cost accepted:** Node.js for the openspec engine; OpenSpec's pace (pinned version, `harness-update` leaves the
  schema alone); five skills with an engine section each.
- **Change:** `changes/C-08-openspec-engine/`.

## D18 — The harness pays for subagents only above a size threshold, reads what the story cites, and reads once
- **Status:** Accepted · 2026-10-10 · decided by: Saúl Pérez (author) ("haz las primeras 2")
- **Decision:** `harness.json → roles` (`auto` default): tester/implementer only for tickets with 3+ criteria or 2+
  implementation files; smaller tickets are `single` with the red still committed as `test:` first. Exploration reads
  decision and closed headings and opens only cited entries; greenfield shortcut when `code` is empty. Execution
  reads the plan once. Gate, `test:`-first commits, `tdd-check`, evidence and validation unchanged.
- **Why:** measured: the harness cost 3.3× bare Claude Code for the same first change; after this, 1.7× ($4.4 vs
  $2.6 per run, 5 runs each), compliance kept. The OpenSpec engine with the same cuts: $4.5, 29 scenarios, 31 tests,
  `validate --strict` 5/5.
- **Discarded:** dropping the gate or the red-first discipline (they are the point); removing evidence/validation.
- **Change:** `changes/C-09-lean/`.
