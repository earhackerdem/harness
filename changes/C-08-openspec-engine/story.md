## C-08: OpenSpec as the change engine, with the harness rules injected through its schema

**Origin:** the blog lab (`memory/research.md#lab-blog-5x`, `#lab-blog-controls`) and Saúl Pérez (author): "son 3 cosas, haz las primeras 2" (2026-10-10).

**Triage:** change — scripts, templates, skills, board, doctor, docs, a decision (2026-10-10)

### Story

As the author of a development project,
I want `harness.json → engine: openspec` to put the change layer on OpenSpec (proposal, delta specs, design, tasks, validate, status, archive) while the harness keeps memory, profiles, hooks, roles, product layer, board and update,
so that I get OpenSpec's larger behaviour contract and its tooling without losing the human gate, the barrier and one red commit per group.

### Acceptance criteria

**AC1 — One command switches the engine**
Given a project, When `make engine-openspec` (or `make new … ENGINE=openspec`) runs,
Then OpenSpec is initialised at the pinned `openspec_version`, the schema `harness-epe` is forked with the harness's `design.md` (Status line, Interface contract, test plan per scenario) and `tasks.md` (Execution per group) templates and injected instructions, `openspec/config.yaml` has the harness rules and operations guidance, and `harness.json` has `engine`, `plan_file: design.md`, `openspec_version`.

**AC2 — The gate lives in design.md**
Given the engine is openspec and `.epe/active` points at `openspec/changes/<id>`, When `design.md` says `Status: DRAFT`, Then editing `code` is blocked; with `Status: APPROVED` it is allowed.

**AC3 — `make epe-new` scaffolds with OpenSpec**
Given the engine is openspec, When `make epe-new SLUG=<id>` runs, Then `openspec new change <id>` has run and `.epe/active` points at it.

**AC4 — Board, doctor and tdd-check understand the layout**
Given OpenSpec changes, When `make board`, `make doctor` and `make tdd-check` run, Then the board renders them (proposal/specs → contract, design → plan, tasks), doctor shows the engine and schema, tdd-check reads the active `tasks.md` for groups.

**AC5 — Skills know both engines; docs say which to pick**
Given the EPE skills, When read, Then each phase has a short "With engine: openspec" section; `docs/engines.md` compares both engines; README and AGENTS point to it.

**AC6 — Green and synced**
Given the three repos, When doctor and skills-check run, Then green (content projects keep `engine: epe`).
