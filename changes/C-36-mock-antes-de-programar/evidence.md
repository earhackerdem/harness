# Evidence — C-36-mock-antes-de-programar (2026-12-30, macOS)

- Red first: commit `test(C-36)`, `check.sh` against the untouched hooks: the mock cases WRONG.
- Green: `bash changes/C-36-mock-antes-de-programar/check.sh .` → 46 ok · 0 WRONG (AC1–AC9, both profiles).
- `make skills-check` → 20 skills · 0 errors. `make doctor` → everything checks out.
- `make checks` → 26 checks, 2024 ok, 3 WRONG. One was this change (C-18 AC6 lists the modules `validation-check` may
  import; `_approvals`, stdlib only, was added to the list: 0 WRONG after). Two are C-12 AC4/AC5 and fail the same way
  on `main`: not from this change (memory/inbox/2026-12-30-c12-falla-en-main.md). So the suite is **not** fully green.
- Deviation from the plan: T1 ran `single` (no tester/implementer agents: the session's hooks were another repo's).
- Not done: adversarial review; a live session in a project with the key on (the hooks were fed payloads).
