## C-01: An optional product layer above the change folders

**Origin:** Saúl Pérez's questions of 2026-10-08 (PRD? brownfield vs greenfield? where do stack and NFRs get decided?), research in `memory/research.md#prd` and `#tech-nfr`.

### Story

As the author of a project started with this harness (solo developer or small team, greenfield or brownfield),
I want an optional layer that fixes product intent, stack and non-functional budget once, above the change folders,
so that stories have a traceable origin and every change inherits the constraints instead of rediscovering them.

### Description

Today the EPE cycle starts at `story.md`. Nothing says where stories come from, where the stack is chosen, where the
non-functional requirements live, or how to enter an existing codebase without documenting it whole. The four SDD
tools studied converge: PRD optional and sized to coordination (BMAD), stack decided after the PRD (Spec Kit plan,
BMAD architect), never a retroactive spec in brownfield (all four). The gap none of them closes: asking whether a team
exists and what stack it already uses.

### Acceptance criteria

**AC1 — Brief in one page**
Given a greenfield project with no `product/` folder,
When the author runs `/product-brief`,
Then `product/brief.md` exists with problem, audience, outcomes, constraints, out of scope, and the skill never asks
for a PRD unless the BMAD rule applies.

**AC2 — PRD only when coordination needs it**
Given a project where more than one person must agree on the product or more than one epic must not diverge,
When the author runs `/product-prd`,
Then `product/prd.md` exists with FR-### and NFR-### items and epics, and each epic can be opened as a change with
`make epe-new SLUG=… STORY=…` carrying an `Origin:` line.

**AC3 — Stack and NFR budget after the PRD, team first**
Given a brief or PRD,
When the author runs `/product-tech-brief`,
Then the skill asks first whether a team exists and what stack it uses (blocking question), proposes 2-3 candidate
stacks with trade-offs only if there is no stack, writes `product/technical-brief.md` with a measurable NFR budget
(stimulus → response → measure, ISO 25010 categories plus operational ones), and records the stack choice as ADRs in
`memory/decisions.md`.

**AC4 — Brownfield entry verifies, never documents**
Given an existing codebase,
When the author runs `/codebase-context`,
Then a short block between `<!-- harness:context -->` markers is proposed for `AGENTS.md` with only verified
conventions, pitfalls and frozen paths (no repo overview, no tech-stack list), and one bounded first change is opened.

**AC5 — Changes inherit the product layer**
Given `product/technical-brief.md` exists,
When `/epe-1-explore` runs on a change,
Then its §4 starts from the NFR budget and its story shows an `Origin:` line, and the calibration ladder in
`AGENTS.md` says when each product artefact is needed.

### Notes

- Everything is optional: a trivial change or a one-story project must pay nothing.
- `product/` is exempt from the plan gate (it is documentation).
