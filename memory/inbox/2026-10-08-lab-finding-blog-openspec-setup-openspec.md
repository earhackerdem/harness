---
date: 2026-10-08
status: done
---

Lab finding (blog-openspec, setup): `openspec init` writes its 7 skills as real folders in `.claude/skills/`; `skills-check` reports them as errors (expects symlinks to `.agents/skills/`). Decide: tolerate third-party real folders (list them as "foreign") or document moving them

**Why it matters:** a green check that goes red on a supported combination teaches people to ignore it

**Status:** ✅ done: C-07, foreign folders reported as information
