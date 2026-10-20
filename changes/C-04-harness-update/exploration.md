# Exploration — C-04-harness-update

Date: 2026-10-08 · Base branch: `main` (no commits) · Explored by: Claude for Saúl Pérez (author)

## 1. Input validation
Six criteria, all observable. AC2/AC4 name the mechanism on purpose (deterministic requirement).

## 2. Coverage per criterion
| AC | What exists today | Verdict |
|---|---|---|
| AC1 | `new-project.sh` rsyncs the layer (`:16-18`), `adopt.sh` places file by file with `put` (never overwrites, `:24-26`); neither records what it placed nor a version. No `VERSION`. | ❌ New |
| AC2, AC3 | Nothing compares installed vs upstream. Research (`research.md#updates`): OpenSpec content-compares and overwrites with a reason; BMAD hashes per file, `.bak` on modified; neither keeps a fork as a first-class state. | ❌ New |
| AC4 | `AGENTS.md` has the `<!-- harness:context -->` markers (C-01); `adopt.sh` appends a `<!-- harness:rules -->` block. Marker pattern is proven in this repo. | 🟡 Partial |
| AC5 | `doctor.sh` prints harness.json fields; `make` targets pattern. | 🟡 Partial |
| AC6 | adopt already maps `docs/` → `docs/harness/`, `Makefile` → `harness.mk`, `CLAUDE.md` → `docs/harness/CLAUDE.md` when they exist. The manifest can record the dest actually used. | 🟡 Partial |

## 3. Looked useful and was not
- Running the project's own copy of the updater: an old updater applying a new layout breaks (BMAD renames issue). The updater runs **from the template** (`$(SRC)/scripts/harness-sync.py`).
- A git-subtree/submodule for the layer: the layer must be plain files the IDEs read at fixed paths; subtree merges conflict in `AGENTS.md`.
- Version-only check: OpenSpec documents the failure ("stale install reports everything up to date"). Always content-compare.

## 4. Non-functional constraints
Python ≥ 3.8 stdlib only; never runs git write commands; exit 0 on a clean run, 1 when conflicts remain, 2 on misuse. Works in both modes. Must not touch: `memory/`, `changes/`, `product/`, `harness.json` (except `harness_version`), `README.md`, `.claude/profile.env`, `.epe/`, project code.

## 5. Classification
**New** feature of the generator/adopt pair. Hints: one script, three subcommands (`manifest`, `status`, `update`); ownership = "placed by the harness and hash equal to source at install".
