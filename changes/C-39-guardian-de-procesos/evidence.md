# Evidence: C-39 (2026-12-31, macOS)

- Red first: `check.sh` against the hooks of `main` (0.8.1): commit «test(C-39)».
- Green: `bash changes/C-39-guardian-de-procesos/check.sh .` → 152 ok · 0 WRONG. C-37: 170 ok.
- `make checks` → 29 checks, 2498 ok, 2 WRONG: C-12 AC4/AC5, which fail the same way on `main`. **Not** fully green.
- `make doctor` → everything checks out. `make skills-check` → 0 errors.
- Probe round by the author agent: 12 of 39 unseen strings missed. Fixed; 6 remain and are limits: a kill over `ssh` or
  `docker exec`, and a pipe into `fly`, `heroku` or `pgcli`. 0 of 17 innocent strings blocked.
- Not done: independent review; a live session in a project; no process was signalled and no database touched.
