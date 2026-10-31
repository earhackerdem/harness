# Evidence — C-15-meta-applied-same-pr

## Red before green
`check.sh <a clean export of main, 0.4.3>`: **8 WRONG, 6 ok**, exit 1 (no lead, no `meta_arrived`, the update says nothing, the rule
is written nowhere; the 6 ok are the cases that must stay silent, which trivially do).

## Green
`check.sh .` on this branch: **22/22 ok**, exit 0 (14 before the review, 8 added by it).

| AC | Cases | Result |
|---|---|---|
| AC1 | `accepted` citing the installed 0.4.3 · `proposed` citing an older 0.4.1 → lead from `_memory.problems` (doctor, memory-check) | ✅ |
| AC2 | 0.5.0 where it lives (0.4.0 only in the «Why») · no «where it lives» line · already `applied` · `rejected` → no lead | ✅ |
| AC3 | `C-99` alone: no lead in doctor; against a template holding `changes/C-99-x`: arrived; against 0.4.2 the 0.4.3 entry has not | ✅ |
| AC4 | `harness-sync.py status` lists the entry under «mark them `applied` in this same PR» | ✅ |
| AC5 | AGENTS.md, `memory/meta-improvements/README.md`, its seed in `epe-0-new/templates`, `docs/updating.md` | ✅ |

## On the real case
odoo-harness `main` (0.4.3, its PR #26 left `memory/meta-improvements/2026-10-30-epe-autopilot.md` at `accepted`):
`_memory.problems` from this branch reports it («cites 0.4.3 … mark it `applied` in the PR that brought it») and
`harness-sync.py status --src <this branch>` lists it under «this same PR» (cites 0.4.3, C-14).

Other checks: C-12, C-13 and C-14 `check.sh` still pass; `scripts/doctor.sh` clean; `check-memory.py` no leads;
`skills-check.py` 17 skills, 0 errors; `py_compile` of `_memory.py` and `harness-sync.py`.

## Adversarial review (one round, one finder)
7 findings, all reproduced and applied with their red first (`check.sh` 15 ok / 7 wrong on the red commit):
- **high** · the field regex missed the format `memory-migrate` writes («**Where it lives (PR, file):**»), 10 of 12 real entries in
  odoo-harness → the field is matched with any suffix, as a bullet, and with the colon in or out of the bold;
- **medium** · a version ending a sentence («0.4.2.») was not seen → the final dot is fine, a longer dotted number is still not;
- **medium** · only the first line of the field was read → the value runs to a blank line or the next «**Field**»;
- **medium** · a C-NN of the project's own `changes/` counted as the template's → excluded when the project also has it;
- **low-medium** · an unreadable entry stopped `update` (a traceback, nothing applied) → skipped one by one, the others still listed;
- **low** · pre-releases and bare `0.4` → documented as known limits in the docstring;
- **low** · AC2-AC5 not in Given/When/Then and `update` untested → rewritten, and `check.sh` now runs `update` too.

Real case after the fixes: odoo-harness `main` lists only `2026-10-30-epe-autopilot.md` (cites 0.4.3, C-14).
