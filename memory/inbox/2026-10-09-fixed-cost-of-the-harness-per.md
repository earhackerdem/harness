---
date: 2026-10-09
status: done
---

Fixed cost of the harness per change: the lab measured ≈ 3× the tokens and 2× the time of bare Claude Code for the same first-change result (`research.md#lab-blog-controls`). Candidates: lighter SessionStart context, skills that load only their phase, no product layer re-read per phase, tester/implementer only above a size threshold, a `--lean` profile. Measure with the same runner

**Why it matters:** the harness has to earn its cost where instructions are imperfect; it cannot cost 3× for the easy case

**Status:** ✅ done: D18, C-09 — 3.3× → 1.7× bare ($8.5 → $4.4 per run), compliance kept; engine arm $4.5 (`research.md#lab-blog-lean`)
