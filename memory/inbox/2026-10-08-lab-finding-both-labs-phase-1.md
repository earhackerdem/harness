---
date: 2026-10-08
status: done
---

Lab finding (both labs, phase 1): the harness `Makefile` is harness-owned, so a project cannot add `test`/`run` recipes without forking it. Fix: `-include project.mk` at the end of the Makefile (and of `harness.mk` in adopt mode); `project.mk` is project-owned and never in the manifest

**Why it matters:** both lab sessions fell back to raw `python3 -m unittest` commands and proposed this upstream

**Status:** ✅ done: C-07, `-include project.mk`
