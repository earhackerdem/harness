# Evidence — C-38 (2026-12-30, macOS)

- Red first: `check.sh` against the hooks of C-37's head: 22 ok · 38 WRONG.
- Green: `bash changes/C-38-puerta-del-mock-revision/check.sh .` → 60 ok · 0 WRONG. C-36: 46 ok. C-37: 170 ok.
- `make checks` → 28 checks, 2254 ok, 3 WRONG: C-12 AC4/AC5 (fail on `main` too) and C-23 AC7.1 (inbox). **Not** fully
  green.
- `make skills-check` → 0 errors. `make doctor` → everything checks out.
- Not done: a live session with the key on.
