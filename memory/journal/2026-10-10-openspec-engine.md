# 2026-10-10 — OpenSpec as the change engine (C-08)

**Who:** Saúl Pérez (author) with Claude.

## Intent
After the lab, Saúl: "haz las primeras 2" (engine + cost). This is the engine.

## What was done
`make engine-openspec` / `make new … ENGINE=openspec`: pinned `openspec init`, `schema fork spec-driven harness-epe`,
harness templates for `design.md` (Status gate, Interface contract, test plan per scenario) and `tasks.md`
(Execution per group), injected instructions in `schema.yaml`, rules and operations guidance appended to
`openspec/config.yaml` (block replaced on rerun), `harness.json` keys. `make epe-new` scaffolds with `openspec new
change` and points `.epe/active`. Board and doctor engine-aware; five skills with an engine section; `docs/engines.md`.

## Verification
End to end on a scratch project (see evidence). First YAML version broke OpenSpec's config parsing (unquoted `: ` in
rule strings); fixed by quoting. doctor + skills-check green ×3.

## Declared debt
- Headless measurement of the engine arm pending (runner update).
