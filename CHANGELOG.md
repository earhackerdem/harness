# Changelog

- 2026-10-20 · 0.4.0 · **Memory is one file per entry** (C-11, from GlobalHealth; Saúl Pérez chose the root fix
  over `merge=union`): `memory/inbox/`, `closed/`, `decisions/`, `research/` and `meta-improvements/` hold one file
  per record with a small frontmatter, and the changelog is built from `changelog.d/` fragments, so two branches that
  each add a record merge without conflicts. Indexes are printed, never committed: `make inbox`, `make closed` (the
  document a review prompt carries), `make changelog`; `make decision-next` gives the next `D<n>`, and
  `make memory-check` catches two branches that took the same one. Existing projects keep working on their old files
  (every reader parses both) until `make memory-migrate`, which moves every record verbatim and writes nothing if a
  single line of the old files would be lost; `make doctor` reminds them. Reproducible check in
  `changes/C-11-memory-per-entry/check.sh`: 35/35 here, 32 wrong against 0.3.3.

- 2026-10-20 · 0.3.3 · **The gates also cover secondary worktrees** (C-10, from GlobalHealth): `_config.relative()`
  measured every path against the main worktree, so a file in a `git worktree` came out "outside the project", and
  `gate-plan`, `lint` and `guard-tests` let it through in silence. Now a path is measured against the worktree that
  holds it, and `gate-plan` reads `.epe/active` there first. Reproducible check in
  `changes/C-10-worktree-gate/check.sh`: 5 wrong before, 11/11 after.
  `guard-browser.py` also lets `file://` through: a local prototype (`product/prototipos/`) has no host and was
  blocked, though it is exactly what the agent should open.

- 2026-10-20 · 0.3.2 · **Archive inside the change's PR** (proposed by Saúl Pérez): `/epe-6-archive` runs as the last
  commit of the same PR, at the end of `/epe-5-apply`, so one merge carries code, specs, CHANGELOG and docs, and a
  rejected PR lands nothing. `.epe/active` points at the archived folder, so a fix that comes out of the validation
  still passes the plan gate. A change merged before archiving keeps the old path (its own archive PR). Updated:
  epe-6-archive, epe-5-apply (step 6), epe-3-execute, AGENTS.md cycle table, docs/epe-cycle.md, README, skills README,
  changes-README and the OpenSpec archive rule.
  **Browser without prompts, behind a fence** (asked by Saúl Pérez): `.claude/settings.json` allows
  `mcp__claude-in-chrome__*` so the exploratory pass no longer asks per click, and the new `guard-browser.py` blocks
  navigation outside localhost, `*.localhost`, `*.test` and `harness.json → browser_hosts`, in both profiles.

- 2026-10-20 · 0.3.1 · **Exploratory pass and harness first** (asked for by Saúl Pérez in GlobalHealth):
  `/epe-3-execute` Final verification gets an explicit step, the agent explores the visible surface in a browser
  and tries to break it before the human validates, and `/epe-5-apply` runs it again over what changed. Defects are
  fixed or escalated, and the human only gets a script the agent walked clean. AGENTS.md § Meta-improvement adds
  **Harness first**: a harness improvement goes before the next product task. The prototype gate (product-discovery,
  epe-2-plan) no longer publishes hosted copies unless asked: the local HTML in the repo is the prototype.

- 2026-10-19 · 0.3.0 · **Domain skills per phase and globs in the gate** (requested by Saúl Pérez while generating
  an Odoo flavor from this template): `harness.json → phase_skills.{explore,plan,execute,review}` lists
  the project's domain skills and the four EPE skills load them in Phase 0, so a stack (Odoo, a FastAPI app…) teaches
  the generic cycle without forking it. `code` and `exempt` accept globs (`vendor/*/docs/`), so a project that hosts
  several repos under one folder can gate their modules and exempt their docs and memory. `harness.json` of the
  template now carries the real version (it said 0.1.0 since 0.2.0).

- 2026-10-18 · 0.2.0 · **Discovery primero** (acordado con Saúl Pérez, análisis "Discovery primero"): skill nuevo
  `/product-discovery` (entrevista anti-simplificación: catálogos, estados, procesos, matriz roles×operaciones;
  plantillas dominio.md y roles-permisos.md; cierre con prototipo navegable etiquetado con criterios). Gate de
  prototipo en epe-2-plan para cambios con pantallas (aprobar = navegar el mock, no leer specs). PRD derivado de
  la matriz; tech-brief pregunta plataforma, interacción, concurrencia y entorno local con defaults explícitos.
  Tooling: `make harness-harvest` (lecciones proyecto→template, solo lectura), `make install-hooks` (gate pre-push
  con prek), `make new` siembra project.mk. epe-3-execute declara la asimetría conftest/tdd-check.

The version is in `VERSION`; projects record the one they run in `harness.json → harness_version`
(`make harness-update`, docs/updating.md).

## 0.1.0 — 2026-10-08
First version. Memory in the repo, EPE cycle with a human gate, profiles, deterministic hooks, multi-IDE, flavors
development/content, `make new` / `make adopt`. Changes of the harness on itself:
- C-01 optional product layer (brief, PRD, technical brief with NFR budget) and brownfield entry (`codebase-context`).
- C-02 tester and implementer agents with an information barrier (`guard-tests`, `make tdd-check`).
- C-03 `/triage`: the calibration ladder as a skill, suggested only without an active change.
- C-04 the layer as a vendored dependency: manifest, `make harness-status` / `harness-update`, `VERSION`, this file.
- C-05 `make board`: a kanban rendered from `changes/`, terminal and self-contained HTML, no state of its own.
