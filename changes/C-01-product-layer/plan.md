# Plan — C-01-product-layer

Status: APPROVED
Date: 2026-10-08 · Approved by: Saúl Pérez (author) on 2026-10-08 ("procede", after the proposal in chat)

## Goal
An optional, cheap product layer (`product/`) with four skills, inherited by the EPE cycle.

## Scope / Non-scope
- In: skills `product-brief`, `product-prd`, `product-tech-brief`, `codebase-context` with templates; `product/` exempt;
  `Origin:` line in story templates; `epe-1-explore` reads `product/`; calibration ladder and product section in
  `AGENTS.md`; docs; skill hints; sync of the agentic layer to the two content projects; D10; journal.
- Out: configurable language (inbox), example project (inbox), a hook that gates on the brief (deliberately none).
- Assumption: the content flavor uses the same layer (brief = editorial line, PRD = editorial plan); no separate templates.

## Scope delta (2026-10-08, Saúl, mid-change)
Saúl asked for two paste-ready prompts in the README (greenfield: clone then define the product; brownfield: clone then
adopt into an existing repo, monorepo or multirepo). Added to scope: `scripts/adopt.sh` + `make adopt` (agentic layer
into an existing repo without replacing files; marked blocks in AGENTS.md/CLAUDE.md; `harness.mk` when a Makefile
exists), `docs/brownfield.md` (monorepo/multirepo), the two prompts, and the empty `<!-- harness:context -->` markers in
`AGENTS.md`. Test added: adopt smoke test on a fake repo with its own AGENTS.md and Makefile.

## Design
`product/` at the root, documentation, exempt from the gate. Skills live in `.agents/skills/<name>/` with their template
in `template.md`. `codebase-context` writes nothing to `AGENTS.md` itself: it proposes the block and the human applies it.

## Files to touch and citer inventory
| File | Change | Cited by |
|---|---|---|
| `.agents/skills/{product-brief,product-prd,product-tech-brief,codebase-context}/` | new | `.agents/skills/README.md`, `AGENTS.md` skills table |
| `.claude/hooks/_config.py`, `harness.json`, `scripts/new-project.sh` | `product/` exempt; skill hints | `docs/ides.md` (hook list unchanged) |
| `templates/{development,content}/story.md` | `Origin:` line | `epe-0-new`, `epe-1-explore` |
| `.agents/skills/epe-1-explore/SKILL.md` | Phase 0 reads `product/` | — |
| `AGENTS.md`, `README.md`, `docs/epe-cycle.md`, `docs/flavors.md` | ladder + product section | `CLAUDE.md` (no change) |
| `Makefile` | `product-init` | `README.md` |
| `memory/decisions.md` (D10), `memory/inbox.md`, `memory/journal/` | record | — |

## Decisions affected
New D10. D2 (synthesis) unchanged; the ladder extends "calibrate, don't ritualize" (AGENTS.md).

## Test plan (one row per AC)
| AC | Test |
|---|---|
| AC1 | `make skills-check` passes; `product-brief/template.md` has the six sections; `make product-init` creates `product/README.md` |
| AC2 | template has FR-/NFR- ids and epics; `make epe-new SLUG=x STORY=product/…` copies with the origin comment (smoke) |
| AC3 | skill text has the blocking team question as step 1 and the ISO 25010 + operational list; ADR instruction present |
| AC4 | skill has markers, exclusion list and "smaller or equal" audit rule; writes nothing itself |
| AC5 | `epe-1-explore` Phase 0 cites `product/`; story templates have `Origin:`; `AGENTS.md` has the ladder; `grep` |

## Gate
`make doctor`, `make skills-check`, `dod-checker` over the skills against this plan's test table.

## Phases
1. Config + templates → 2. Skills → 3. AGENTS/docs/Makefile → 4. Memory + sync to content projects → 5. Verify.
