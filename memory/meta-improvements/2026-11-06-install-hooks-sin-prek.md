---
date: 2026-11-06
status: applied
---

From Saúl Pérez: fix `install-hooks`, which left a pre-push gate that blocks every push where prek is not configured (C-27, 0.5.6)

**Why:** measured 2026-11-06 in a derived project: `make install-hooks`, run for C-26's commit-msg hook, also wrote `.git/hooks/pre-push`
(`uvx prek run …`); the next `git push` failed with «No `prek.toml` or `.pre-commit-config.yaml` found». The script predates C-26 and nobody had run
it there. It also aborted before installing anything when the repo had no `origin/HEAD`.

**Where it lives:** 0.5.6, C-27 (`changes/C-27-install-hooks-sin-prek/`): `scripts/install-hooks.sh`, the Makefile line. Projects get it with
`make harness-update`, then `make install-hooks` again (it removes the gate it had installed).

**Left as it was, on purpose:** the pre-push body and its `branch-flow.py` base; `doctor.sh` (it warns about the commit-msg only); no attempt to
detect prek's presence in `PATH` (the config file is what makes the gate meaningful).
