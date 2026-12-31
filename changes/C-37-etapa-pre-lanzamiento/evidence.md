# Evidence — C-37 (2026-12-30, macOS)

- Red first: commit `test(C-37)`, 21 ok · 45 WRONG against the untouched hooks.
- Green: `bash changes/C-37-etapa-pre-lanzamiento/check.sh .` → 66 ok · 0 WRONG (AC1–AC6, both profiles).
- `make checks` → 27 checks, 2091 ok, 2 WRONG: C-12 AC4/AC5, which fail the same way on `main`. **Not** fully green.
- `make skills-check` → 0 errors. `make doctor` → everything checks out.
- Not done: adversarial review; a live session in a project with the key; no real database was touched.
