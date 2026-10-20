# Validation — C-01-product-layer

For: Saúl (author). Non-technical. Where: this repo, in an agent session.

## What changes, in one sentence
Before the first story you can, optionally, fix the product (brief), agree on it (PRD) and decide stack and quality
budget (technical brief); existing codebases enter by verifying context, not by documenting the system.

## Steps (one per acceptance criterion)
### AC1 — brief
1. `make product-init`, then in the agent `/product-brief` with a one-line idea.
- [ ] You get one interview round and a one-page `product/brief.md` that ends with "PRD needed? yes/no" and why.

### AC2 — PRD only when needed
1. Say "two teams must agree on this" and run `/product-prd`.
- [ ] `product/prd.md` has FR-/NFR- ids, epics with stories, and you can open one with `make epe-new SLUG=… STORY=…`;
      the story shows `Origin: product/prd.md § E1`.

### AC3 — technical brief, team first
1. Run `/product-tech-brief`.
- [ ] The FIRST thing it asks is whether you have a team and what stack it uses; with an answer like "Laravel team" it
      does not propose other stacks; without one it proposes 2-3 with trade-offs; `product/technical-brief.md` has a
      measurable NFR table and `memory/decisions.md` gains ADRs.

### AC4 — brownfield
1. In any existing repo: `make adopt DEST=<repo>` from the harness, then `/codebase-context` there.
- [ ] Nothing of your code changed; your `AGENTS.md`/`Makefile` kept their content with a block appended; the agent
      shows a short block (no directory tree, no stack list) before writing it; it proposes one small first change.

### AC5 — inheritance
1. Open a change in a project with a technical brief and run `/epe-1-explore`.
- [ ] Its §4 starts from the NFR budget; `AGENTS.md` shows the calibration ladder.

## What it does NOT do yet
- No hook gates on `product/`: it is traceability, not a compuerta.
- No language setting.

## How to report a problem
Open an inbox row in `memory/inbox.md` with the AC number and the literal text that failed.
