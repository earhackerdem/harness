# Exploration — C-08-openspec-engine

Date: 2026-10-10 · Explored by: Claude for Saúl Pérez (author)

Verified on a scratch project with openspec 1.14.1 (2026-10-10): `openspec schema fork spec-driven <name>` copies `schema.yaml` (artifacts with `template`, `instruction`, `requires`) and `templates/{proposal,spec,design,tasks}.md` into `openspec/schemas/<name>/`; `openspec/config.yaml` accepts `schema:`, per-artifact `rules:` and `operations.apply/archive.guidance`; `openspec new change <id>` creates the folder with `.openspec.yaml`; `openspec status --json` lists artifact paths and completion. That is the whole injection surface the harness needs: templates for the gate and Execution, instructions for the agent, rules for validate/instructions. Everything else (hooks, board, tdd-check) already keys off `.epe/active` and `plan_file` (C-07). Classification: **Extension**.
