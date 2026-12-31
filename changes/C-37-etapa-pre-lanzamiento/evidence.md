# Evidence — C-37 (2026-12-30, macOS)

- Red first: commit `test(C-37)`, 21 ok · 45 WRONG against the untouched hooks.
- Green: `bash changes/C-37-etapa-pre-lanzamiento/check.sh .` → 66 ok · 0 WRONG (AC1–AC6, both profiles).
- `make checks` → 27 checks, 2091 ok, 2 WRONG: C-12 AC4/AC5, which fail the same way on `main`. **Not** fully green.
- `make skills-check` → 0 errors. `make doctor` → everything checks out.
- Not done: adversarial review; a live session in a project with the key; no real database was touched.

## After the adversarial review (2026-12-30)

- Correction: the `make checks` line above was measured before the last commit. At that head there were **3** WRONG, not
  2: C-23 AC7.1 also fails (it compares `epe-4-review` with `origin/main`, so any branch that edits that skill trips it).
- Confirmed findings applied, each with its case (`R30` in `check.sh`): `protected_branches` can no longer be replaced to
  unpublish a migration; a commit with `CLAUDECODE` cleared is refused; destructive commands inside wrappers, pipes and
  heredocs; missing spellings; false positives (`which dropdb`, `alembic revision -m downgrade`, …); the three sentences
  of the stage rule in every skill that states it.
- `bash changes/C-37-etapa-pre-lanzamiento/check.sh .` → 170 ok · 0 WRONG.
- `make checks` → 27 checks, 2194 ok, 3 WRONG: C-12 AC4/AC5 and C-23 AC7.1. **Not** fully green.
