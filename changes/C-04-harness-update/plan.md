# Plan — C-04-harness-update

Status: APPROVED
Date: 2026-10-08 · Approved by: Saúl Pérez (author) on 2026-10-08 ("procede", after the OpenSpec/BMAD research and the proposed design: version, manifest, update that skips forks, removes retired files, records the change)

## Goal
A project can take any newer harness with one command, with nothing of its own lost, every skipped file named, and the update left as a reviewable change.

## Scope / Out of scope
- In: `VERSION`, `CHANGELOG.md`, `scripts/harness-sync.py` (manifest · status · update), hooks in `new-project.sh` and `adopt.sh`, `harness_version` in `harness.json` (template and projects), `make harness-status` / `make harness-update`, doctor line, `docs/updating.md`, AGENTS.md rule (no in-place edits of owned files in a project), README section, D13, inbox rows, sync to the content projects (manifest written for them in `new` mode).
- Out: automatic journal/change creation (the agent does it, as for any change); polyrepo fan-out (one `make harness-update` per repo is enough for now); updating the adopt-appended `<!-- harness:rules -->` blocks (reported, not rewritten).
- Assumption: ownership is decided at install by hash equality with the source; a file adopt skipped is never owned.

## Design
- Owned set = files under `.agents/`, `.claude/hooks`, `.claude/agents`, `.claude/settings.json`, `.claude/profile.env.example`, `.cursor/`, `.github/hooks`, `.github/copilot-instructions.md`, `.vscode/`, `scripts/`, `docs/*.md`, `Makefile`, `AGENTS.md`, `CLAUDE.md` in the template, minus `*-workspace`, `__pycache__`. Dest mapping: `new` identical; `adopt` → `docs/harness/`, `harness.mk`, `docs/harness/CLAUDE.md` (existence decides, recorded in the manifest).
- Normalisation: a file with both context markers is hashed with the block body blanked, so filling the block is not a fork; on overwrite the project's block body is spliced into the new content.
- States per file: up-to-date · update · add · remove · forked (no upstream change) · conflict (forked + upstream changed) · unmanaged (exists locally, not in manifest, differs). `FORCE=1` turns forked/conflict into overwrite with `.harness-bak`.
- Discarded: `.bak` by default (BMAD: silent loss in practice); version-only freshness (OpenSpec's documented failure); a second `changes/`.

## Interface contract
```
python3 <SRC>/scripts/harness-sync.py manifest --root <project> --src <SRC> --mode new|adopt
python3 <SRC>/scripts/harness-sync.py status   --root <project> --src <SRC>
python3 <SRC>/scripts/harness-sync.py update   --root <project> --src <SRC> [--force]
make harness-status SRC=<template> · make harness-update SRC=<template> [FORCE=1]
exit: 0 clean (forks are a legitimate steady state) · 1 conflicts remain after update · 2 misuse (no manifest, no VERSION, bad path)
manifest: .agents/harness-manifest.json {harness_version, mode, installed, files: {dest: {src, sha256}}}
```

## Files to touch and citer inventory
| File | What changes | Anchor | Who cites it |
|---|---|---|---|
| `VERSION`, `CHANGELOG.md` | new | — | doctor, README, docs/updating |
| `scripts/harness-sync.py` | new | — | Makefile, new-project, adopt, docs |
| `scripts/new-project.sh`, `scripts/adopt.sh` | manifest + version | after skills-link | — |
| `harness.json` (3 repos) | `harness_version` | `"name"` | doctor |
| `Makefile` | 2 targets | `## --- setup ---` | skills-check |
| `scripts/doctor.sh` | version + manifest line | harness.json block | — |
| `docs/updating.md`, `docs/brownfield.md`, `README.md`, `AGENTS.md` | section / rule | § Meta-improvement | — |
| `memory/decisions.md` D13, `memory/inbox.md` | record | after D12 | — |

## Tickets
| ID | Type | Description | AC | Execution |
|---|---|---|---|---|
| T-01 | development | `harness-sync.py` + scratchpad scenario tests | AC1–AC4, AC6 | single (orchestrator plays both roles: no runner, no commits in this repo; declared) |
| T-02 | configuration | VERSION, CHANGELOG, Makefile, doctor, generator/adopt hooks, harness_version ×3 | AC1, AC5 | single |
| T-03 | docs | updating.md, brownfield, README, AGENTS rule, D13, inbox | — | single |
| T-04 | configuration | manifests for the two content projects; checks ×3 | AC5 | single |

## Test plan
| AC | Test |
|---|---|
| AC1 | `make new` → manifest with N files, version; `make adopt` on a repo with own Makefile/AGENTS.md → `harness.mk`, `docs/harness/*`, no `AGENTS.md` |
| AC2 | scenario: template copy v0.1.1 with a changed hook; project forks `scripts/worktrees.py`; update → hook overwritten, worktrees listed forked; second template changes worktrees too → conflict listed, kept; `--force` → overwritten + `.harness-bak` |
| AC3 | template copy adds `docs/new.md`, removes `docs/flavors.md` → added / removed; a forked removed file is kept |
| AC4 | project fills context block; template changes rules → new rules + same block; editing outside the block → forked |
| AC5 | `status` writes nothing (hash of tree before/after); `update` rewrites version + manifest; doctor prints version |
| AC6 | adopt scenario above, then update: `docs/harness/*.md` and `harness.mk` refreshed, project files untouched |

## Risks and regressions
`new-project.sh` and `adopt.sh` must still produce green `doctor`; the Makefile target names must pass skills-check; the script must never follow symlinks out of the project (`.claude/skills`).

## Gate that closes the work
Scenario tests above; doctor + skills-check green ×3.

## Delivery phases
1. Script + scenarios. 2. Wiring (version, Makefile, doctor, generator, adopt). 3. Docs + memory. 4. Manifests for the content projects.
