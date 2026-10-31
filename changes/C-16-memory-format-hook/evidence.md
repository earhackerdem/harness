# Evidence — C-16-memory-format-hook

## Red before green
`check.sh .` on the red commit (`test(C-16)`, code of 0.4.4): **12 WRONG, 11 ok**, exit 1 (`lint.py` lets every broken entry
through, the Stop hook says nothing, `entry_problems` does not exist, the rule is written nowhere; the 11 ok are the cases that
must stay silent, plus the C-11 and C-15 checks).

## Green
`check.sh .` on this branch: **38/38 ok**, exit 0 (23 before the review, 15 added by it).

| AC | Cases | Result |
|---|---|---|
| AC1 | no frontmatter (shows the block to paste; a decision's carries `id: D<n>`, a verdict's does not pick the state) · `Status:`/`Date:` (says keys are lowercase) · `date: 31/10/2026` (says the shape) · `status: pendiente` · `state:` in an inbox note (names `status:`) · `status:` in a verdict (names `state:`) · no `date:` → `lint.py` exit 2 naming the file and the allowed values | ✅ |
| AC2 | a valid entry · one with a BOM before the frontmatter · a README · a journal entry · a research note · a decision without date · markdown outside `memory/` → exit 0, silent | ✅ |
| AC3 | Stop with no transcript: a broken entry committed in the branch and an untracked one written by the shell → block listing both; the base's broken entry is not listed; the next Stop passes; a clean branch passes; a non-ASCII name (`señal.md`); a new broken entry later in the same session blocks again, the same set does not; a tracked entry broken in the tree; the journal reminder next to it; a clone with `origin` (base `origin/HEAD`) | ✅ |
| AC4 | `problems()` calls `entry_problems` and gives the same messages as `file_problems` for the same entry; C-11 and C-15 checks exist and pass | ✅ |
| AC5 | CLAUDE.md (hook table and the known-limit paragraph), docs/memory.md, memory/README.md and its seed | ✅ |

## On the real case
odoo-harness `main` (2026-10-31): `lint.py` from this branch, fed an edit of each of the five entries `memory-check` flags, exits 2
for each with its fix: «no frontmatter: start the file with `---` / `date: YYYY-MM-DD` / `status: open` / `---`», «unknown status
`pendiente`», and three «it says `state:`, and inbox/ uses `status:`».

Other checks: C-11, C-14, C-15 `check.sh <root>` and C-12, C-13 `check.sh .claude/hooks` pass; `scripts/doctor.sh` clean;
`check-memory.py` no leads; `skills-check.py` 17 skills, 0 errors; `py_compile` of the three hooks.

## Adversarial review (one round, one finder)
6 findings, all reproduced as red first (`check.sh` 29 ok / 9 wrong on the red commit), 5 applied, 1 deferred:
- **medium** · git quotes non-ASCII paths, so a broken `señal.md` written by the shell never reached the close's check → the
  listings use `-z`;
- **medium** · one marker per session silenced a second broken entry written later in the same session → the marker keeps the set
  of problems it reported; a different set blocks again, the same set does not;
- **low** · the block to paste lacked `id:` for a decision and picked `state: frozen` for a verdict → `id: D<n>` (make
  decision-next) and `state: <frozen | reopenable | deferred | partial>`;
- **low** · `Status:`/`Date:`, a date in another shape and a BOM gave misleading messages → «keys are lowercase», «`date:` is
  `31/10/2026`, not YYYY-MM-DD», and `parse` ignores a leading BOM;
- **low** · coverage: the journal path, the `origin` base, a tracked entry broken in the tree, a missing C-11/C-15 check, AC4 by
  name only → cases added (they passed already: coverage, not bugs);
- **low** · the README did not say only touched entries count, nor that `lint: false` turns the edit-time check off → written;
- **deferred** · VS Code's input keys for PostToolUse/Stop (`filePath`, `sessionId`), unverified and pre-existing →
  `memory/closed/2026-10-31-c16-vscode-input-keys.md`.
A single round does not prove there is nothing; it proves that round did not see it.
