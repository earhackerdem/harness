# Evidence: C-39 (2026-12-31, macOS)

- Red first: `check.sh` against the hooks of `main` (0.8.1): commit «test(C-39)».
- Green: `bash changes/C-39-guardian-de-procesos/check.sh .` → 152 ok · 0 WRONG. C-37: 170 ok.
- `make checks` → 29 checks, 2498 ok, 2 WRONG: C-12 AC4/AC5, which fail the same way on `main`. **Not** fully green.
- `make doctor` → everything checks out. `make skills-check` → 0 errors.
- Probe round by the author agent: 12 of 39 unseen strings missed. Fixed; 6 remain and are limits: a kill over `ssh` or
  `docker exec`, and a pipe into `fly`, `heroku` or `pgcli`. 0 of 17 innocent strings blocked.
- Not done: independent review; a live session in a project; no process was signalled and no database touched.

## After the independent review (2026-12-31)
The numbers above are the first version's.

- Round 1 (3 finders, 2 validators): 14 code findings confirmed, 9 of them regressions, one high; 5 on tests and delivery.
- Trimmed on the maintainer's word: the database detection is main's again, plus the two holes; the kill rule fixed.
- Red: 118 ok · 46 WRONG (commit «casos en rojo de la revisión independiente»). Green: C-39 164 ok · 0 WRONG; C-37 170 ok.
- `make checks` → 29 checks, 2510 ok, 2 WRONG (C-12 AC4/AC5, already on main). `make doctor`, `make skills-check` ok.
- Round 2 over `guard-commands.py` (2 finders, 1 validator): 7 confirmed, **not applied yet**. The worst: an attached
  `sudo -uroot` hides the command from every rule, a regression against main introduced by the fix.

## Round-2 fixes applied (2026-12-31)
Earvin Saúl Pérez Ramos approved five of the seven: `sudo -uroot`, arrays and `mapfile`, `xargs -J/-R/-S/--max-args`,
`kill -0` beside an identified kill, and file names read as listers. Supersedes «not applied yet» above.

- Red: 172 ok · 40 WRONG (20 cases, both profiles). Green: C-39 212 ok · 0 WRONG; C-37 170 ok.
- `make checks` → 29 checks, 2558 ok, 2 WRONG (C-12 AC4/AC5, already on main). `make doctor`, `make skills-check` ok.
- Against main: 8698 strings (literals from the review scripts and check outputs, plus a wrapper matrix) through both
  `evaluate()`, both profiles, persistent database, on a repo on `main`: none blocked or warned by main passes now.
- Against the previous tip: the only verdicts that got looser are file names read as listers and `kill -0`.
- **Not reviewed independently**: these fixes (the skill stops at two rounds). Applied by the author agent, no fixer.
- Deferred (memory/closed/): stray literals in `python -c`; slow on artificial input. Also not seen: `mapfile -d ''`.
