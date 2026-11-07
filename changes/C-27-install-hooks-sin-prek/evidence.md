# Evidence — C-27-install-hooks-sin-prek

| AC | Test | Result |
|---|---|---|
| AC1 | no prek config, no `origin/HEAD`: exit 0, `commit-msg` yes, `pre-push` no, reason printed, a real `git push` to a local bare remote goes through, second run identical | ok (6 cases) |
| AC2 | `prek.toml` and `.pre-commit-config.yaml` each install the marked gate that still calls `branch-flow.py base` | ok (4) |
| AC3 | config removed: our gate goes; a foreign `pre-push` stays | ok (2) |
| AC4 | run from a worktree: exit 0, the hook lands in the common dir | ok (2) |
| AC5–AC6 | Makefile text, script text, release files, private-name grep | ok |

- `check.sh` → 22 ok · 0 WRONG; against 0.5.5 (`main`) 16 WRONG (red). `make checks` → 18 checks · 1644 ok · 0 WRONG. C-26's release asserts are now «0.5.5 or later».
- The bug was reproduced for real before the fix: a `git push` from a derived project failed with «No `prek.toml` or `.pre-commit-config.yaml` found».
- Not verified: a project that does have prek installed running the gate end to end (the body is unchanged from 0.5.4; only whether it is installed changed).
