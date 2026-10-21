---
date: 2026-10-08
status: done
---

Product layer, part 2: `product/technical-brief.md` between PRD and stories, produced by a skill that FIRST asks "is there a team, and what stack do they use?" (brownfield: the existing stack wins), then proposes 2-3 candidate stacks from the PRD constraints with trade-offs, and fixes the **NFR budget** as measurable statements (ISO 25010 categories, stimulus → response → measure) that every change's `exploration.md` §4 inherits. Stack choices land as ADRs in `memory/decisions.md`. Research in `research.md#tech-nfr`

**Why it matters:** the PRD is technology-agnostic by design; nobody closes the gap between "what" and "with what / how well", and each change re-discovers it

**Status:** ✅ done: D10, skill product-tech-brief (team first, NFR budget, ADRs)
