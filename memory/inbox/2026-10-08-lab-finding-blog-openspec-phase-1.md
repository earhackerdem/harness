---
date: 2026-10-08
status: done
---

Lab finding (blog-openspec, phase 1): `gate-plan.py` should read a configurable plan path (`harness.json → plan_file`, default `<active>/plan.md`) or OpenSpec's own state, so a project using OpenSpec as change layer does not need a bridge `plan.md` per change. The lab session bridged it by itself: `.epe/active` → `openspec/changes/<id>/plan.md` with the Status line (its D3)

**Why it matters:** one bridge file per change is friction that will be skipped

**Status:** ✅ done: C-07, `harness.json → plan_file`
