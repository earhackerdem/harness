# Evidence — C-38 (2026-12-30, macOS)

- Red first: `check.sh` against the hooks of C-37's head: 22 ok · 38 WRONG.
- Green: `bash changes/C-38-puerta-del-mock-revision/check.sh .` → 60 ok · 0 WRONG. C-36: 46 ok. C-37: 170 ok.
- `make checks` → 28 checks, 2254 ok, 3 WRONG: C-12 AC4/AC5 (fail on `main` too) and C-23 AC7.1 (inbox). **Not** fully
  green.
- `make skills-check` → 0 errors. `make doctor` → everything checks out.
- Not done: a live session with the key on.

## Review of PR #31 (2026-12-31): 15 confirmed findings, applied
- Red: 79 ok · 56 WRONG. Green: C-38 135 ok · C-36 46 ok · C-37 170 ok, 0 WRONG each.
- `make checks`: 28 checks, 2330 ok, 2 WRONG (C-12 AC4/AC5, already failing on main). `make skills-check` 0 errors,
  `make doctor` ok.
- One C-36 fixture carried a fingerprint the review layer never emits (`abc`); now 12 hex.
- Limits kept: `No.` / `sin mock` on two lines waives; a message that is only pasted approval text counts; in an
  `/epe-autopilot` request «…, sin mock» waives whatever precedes the comma; a new folder under `_archive/` with no
  `Screens:` line has no mock gate (as before); `git merge-tree --write-tree` needs git 2.38, older git keeps the block.
  Not tried in a live session, VS Code or Cursor.

## Second round over the fixes (2026-12-31): 8 findings, all applied
Two high (words after the pasted approval text recorded it; «sin mock, no» waived). Each has a case in check.sh. The
copied approval text now needs both its lines. No third round (`/epe-4-review` § 5).
