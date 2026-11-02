---
id: D10
date: 2026-10-08
status: accepted
---

## D10 — An optional product layer above the change folders, and a brownfield entry that verifies instead of documenting
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez ("procede", after the research in `research.md#prd` and `#tech-nfr`)
- **Decision:** `product/` (never gated) with three optional artefacts in order: `brief.md` (one page), `prd.md` only
  under BMAD's rule (*"more than one person must agree on what the product is, or more than one epic must not
  diverge"*), and `technical-brief.md`, which asks **first** whether a team exists and what stack it already uses (an
  existing stack wins), proposes candidate stacks only otherwise, and fixes a measurable **NFR budget** (ISO 25010 plus
  operational categories) that `/epe-1-explore` §4 inherits; stack choices land as ADRs. Brownfield enters with
  `/codebase-context`: a short verified block between `<!-- harness:context -->` markers in `AGENTS.md`, never a
  retroactive spec, then one bounded change. `make adopt` brings the harness into an existing repo without replacing
  files; `docs/brownfield.md` covers monorepo (one harness, `code` lists the packages) and multirepo (adopt per repo,
  one product layer in the owning or hub repo). The README opens with two paste-ready prompts (greenfield, brownfield).
- **Why:** four SDD tools converge on "no retroactive spec, bounded first change, conventions in a short verified
  file" and the only one with a PRD (BMAD) makes it optional and sized to coordination; none asks about the existing
  team's stack, which Saúl identified as the gap between a technology-agnostic PRD and the first plan.
- **Discarded:** a mandatory brief or PRD gate (contradicts "calibrate, don't ritualize"); a generated
  `architecture.md` or codebase documentation (BMAD retired its own: *"agents read code better than prose about code"*).
- **Change:** `changes/C-01-product-layer/` (first EPE change of the harness on itself).
- **Extended by D19** (2026-11-02): a project that picks a lane (`harness.json → track`) writes the PRD with Given/When/Then
  criteria under each story, even for one person in the mvp lane.
