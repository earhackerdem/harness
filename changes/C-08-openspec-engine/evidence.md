# Evidence — C-08-openspec-engine

Date: 2026-10-10 · Branch: `main` (no commits) · Executed by: Claude for Saúl Pérez (author)

| Check | Result | Verdict |
|---|---|---|
| `make new … ENGINE=openspec` on a scratch project | `harness.json` engine=openspec, plan_file=design.md, openspec_version=1.14.1; `openspec/config.yaml` schema harness-epe + harness rules block; `schema.yaml` with 2 injected HARNESS instructions; templates with Status line and Interface contract | ✅ |
| YAML rules | first version produced "rules.design[0] is a mapping" warnings (unquoted `: `); quoted every item; rerun: no warnings; rerun of `make engine-openspec` replaces its block instead of appending twice | ✅ |
| `make doctor` / `make skills-check` in the scratch project | engine line green; 7 OpenSpec skills listed as foreign, 0 errors | ✅ |
| `make epe-new SLUG=add-authors` | `openspec new change` ran; `.openspec.yaml` says `schema: harness-epe` (the CLI's creation message prints the default name: cosmetic); `.epe/active` = `openspec/changes/add-authors` | ✅ |
| Gate on `design.md` | `Status: DRAFT` → edit of `src/a.py` blocked · `Status: APPROVED` → allowed | ✅ |
| `openspec status --change` / `instructions design|tasks` | status lists the four artifacts; instructions carry the harness text (Status, Interface contract; `test→impl` ×7) | ✅ |
| `make board` with an OpenSpec change | renders it (title from proposal, plan status and approver from design, Execution tags from tasks) | ✅ |
| `make doctor` + `make skills-check` ×3 (template and content projects, engine epe) | green | ✅ |

Traceability: AC1 → rows 1–2 · AC2 → row 5 · AC3 → row 4 · AC4 → rows 3, 7 · AC5 → skills-check + docs/engines.md · AC6 → row 8.

## Declared debt
- Not exercised by a full headless run yet (the runner's `openspec` arm still uses the lab's manual setup; next lab uses `ENGINE=openspec`).
- `exploration.md` is a harness file next to OpenSpec's artifacts, not an artifact in its DAG.
- `openspec validate --strict` warns on long requirement texts; the rule in config asks for short ones, but it is prose.
