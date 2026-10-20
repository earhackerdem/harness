# 2026-10-10 — Lean harness and OpenSpec engine measured (C-09 closes; C-08 measured)

**Who:** Saúl Pérez (author) with Claude as headless operator.

## Intent
Saúl: "haz las primeras 2" (engine, cost); the measurement is part of doing them.

## What was done
C-09: roles above a size threshold (`roles: auto`), headings-only exploration with a greenfield shortcut, read-once
execution. Runner arms `harness-lean` and `openspec-engine` (the latter generated with `ENGINE=openspec`), 5 runs
each, launched with `nohup … & disown` (survived; no session loss this time). Results in `research.md#lab-blog-lean`.
Also generated `~/projects/personal/blog-manual/` (engine openspec, supervised, initial commit, START-HERE.md) for
Saúl's manual test. Mistake fixed on the way: a sync overwrote the two content projects' root READMEs; regenerated.

## Verification
10/10 `end_turn`; harness-lean $4.4/run (1.7× bare, was 3.3×), compliant 5/5 by intent; openspec-engine $4.5, 5/5,
29 scenarios, 31 tests, `validate --strict` 5/5. doctor + skills-check green ×3.

## Declared debt
- Strict metric flags one `feat:` scaffold commit before the first `test:`; `chore:` would be the right label.
- Second increment, cold session and content flavor remain unmeasured (Saúl's manual test is next).
