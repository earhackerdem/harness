# Evidence — C-16-memory-format-hook

## Red before green
`check.sh .` on the red commit (`test(C-16)`, code of 0.4.4): **12 WRONG, 11 ok**, exit 1 (`lint.py` lets every broken entry
through, the Stop hook says nothing, `entry_problems` does not exist, the rule is written nowhere; the 11 ok are the cases that
must stay silent, plus the C-11 and C-15 checks).

## Green
`check.sh .` on this branch: **23/23 ok**, exit 0.

| AC | Cases | Result |
|---|---|---|
| AC1 | no frontmatter (shows the block to paste) · `status: pendiente` · `state:` in an inbox note (names `status:`) · `status:` in a verdict (names `state:`) · no `date:` → `lint.py` exit 2 naming the file and the allowed values | ✅ |
| AC2 | a valid entry · a README · a journal entry · a research note · a decision without date · markdown outside `memory/` → exit 0, silent | ✅ |
| AC3 | Stop with no transcript: a broken entry committed in the branch and an untracked one written by the shell → block listing both; the base's broken entry is not listed; the next Stop passes; a clean branch passes | ✅ |
| AC4 | `problems()` calls `entry_problems`; C-11 and C-15 checks still pass | ✅ |
| AC5 | CLAUDE.md (hook table and the known-limit paragraph), docs/memory.md, memory/README.md and its seed | ✅ |

## On the real case
odoo-harness `main` (2026-10-31): `lint.py` from this branch, fed an edit of each of the five entries `memory-check` flags, exits 2
for each with its fix: «no frontmatter: start the file with `---` / `date: YYYY-MM-DD` / `status: open` / `---`», «unknown status
`pendiente`», and three «it says `state:`, and inbox/ uses `status:`».

Other checks: C-11, C-14, C-15 `check.sh <root>` and C-12, C-13 `check.sh .claude/hooks` pass; `scripts/doctor.sh` clean;
`check-memory.py` no leads; `skills-check.py` 17 skills, 0 errors; `py_compile` of the three hooks.
