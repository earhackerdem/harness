## C-04: The harness layer inside a project is a vendored dependency with an explicit update path

**Origin:** Saúl Pérez (author), 2026-10-08: "I want to keep updating this harness without it affecting the product being developed", after asking whether `changes/` should be split, and after the research on how OpenSpec and BMAD update (`memory/research.md#updates`).

**Triage:** change — touches scripts, hooks' config, docs and a gate; one story (2026-10-08)

### Story

As the author of a product generated or adopted from this harness,
I want `make harness-update SRC=<template>` to bring the newer harness files into my project, overwrite only what I never touched, list what I forked, preserve my `AGENTS.md` context block, remove what upstream retired and record the version,
so that improvements to the harness reach my project as one small reviewable change, and my own work (memory, changes, code, forked hooks) is never clobbered.

### Acceptance criteria

**AC1 — Ownership is recorded at install**
Given `make new` or `make adopt` runs,
When they finish,
Then the project has `.agents/harness-manifest.json` (version, mode, one entry per harness-owned file with its sha256 and source path) and `harness.json → harness_version`; files the harness did not place (project files, files adopt skipped) are not in the manifest.

**AC2 — Untouched files are updated, forked files are kept and listed**
Given a project whose manifest matches the installed files except one file edited locally,
When `make harness-update SRC=<newer template>` runs,
Then files whose local hash equals the manifest hash and differ upstream are overwritten; the edited file is skipped and listed as forked (with "upstream changed: merge by hand" when both changed); `FORCE=1` overwrites it leaving `<file>.harness-bak`.

**AC3 — Added and removed upstream**
Given upstream added a file and retired another,
When the update runs,
Then the new file is copied and added to the manifest; the retired file is deleted if untouched locally, kept and listed if forked.

**AC4 — AGENTS.md keeps the project's context block**
Given the project filled `<!-- harness:context -->…<!-- /harness:context -->` and upstream changed the rules,
When the update runs,
Then the new rules land and the block body is the project's; a project that edited the rules outside the block is listed as forked.

**AC5 — Dry run, version and record**
Given any project,
When `make harness-status SRC=<template>` runs,
Then it prints the same plan without writing; after a real update `harness_version` and the manifest are rewritten, skill symlinks regenerated, and the output says the next step is one small change folder plus journal entry. The template carries `VERSION` and `CHANGELOG.md`; `make doctor` shows the version.

**AC6 — Adopt mode**
Given a project adopted with its own `Makefile` and `AGENTS.md`,
When the manifest is written and later updated,
Then owned paths are `harness.mk`, `docs/harness/*.md` and the agentic layer; the project's `AGENTS.md` and `Makefile` are never in the manifest.
