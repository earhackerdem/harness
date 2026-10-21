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
