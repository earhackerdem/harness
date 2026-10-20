# 2026-10-08 — The optional product layer and the brownfield entry (change C-01-product-layer)

**Who:** Saúl Pérez (author) with Claude.

## Intent
Saúl's three questions of the day: should the flow ask for a PRD (optionally)? how do SDD tools handle brownfield vs
greenfield? and where do stack and non-functional requirements get decided, since the PRD stays at product level? Then
"procede", and mid-change: two paste-ready prompts in the README (greenfield; brownfield with monorepo/multirepo).

## What was done
First EPE change of the harness on itself (`changes/C-01-product-layer/`, plan approved by Saúl's "procede"):
- Skills `product-brief`, `product-prd`, `product-tech-brief` (team and existing stack first, then candidates, then the
  measurable NFR budget; ADRs), `codebase-context` (verify into an `AGENTS.md` block between markers; never document
  the system; one bounded change). Templates for the three artefacts and `product/README.md`.
- `product/` exempt from the plan gate (defaults, harness.json, generator); `Origin:` line in story templates;
  `/epe-1-explore` inherits the NFR budget and the epic's FR/NFR ids.
- `make adopt` (`scripts/adopt.sh`): the harness into an existing repo without replacing files; marked blocks appended
  to existing `AGENTS.md`/`CLAUDE.md`; `harness.mk` when a Makefile exists; docs in `docs/harness/`.
- `docs/brownfield.md` (monorepo: one harness, `code` lists packages; multirepo: adopt per repo, one product layer in
  the owning or hub repo); calibration ladder and product section in `AGENTS.md` with empty context markers; README with
  the two prompts; D10; research fiched in `research.md#prd` and `#tech-nfr`.
- Agentic layer synced to marca-earhackerdem and curso-procesos-devs (their memory untouched).

## Verification
See `changes/C-01-product-layer/evidence.md`.

## Declared debt
- The skills are untested in a real greenfield interview; the first project that uses them is the test.
- `make adopt` tested on a fake repo with AGENTS.md + Makefile; not yet on a real monorepo.
- Configurable language still in the inbox.
