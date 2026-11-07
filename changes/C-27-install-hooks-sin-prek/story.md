## C-27: `install-hooks` without a prek config

**Origin:** Saúl Pérez (author), 2026-11-06: «procede con el install hooks», after `make install-hooks` (needed for C-26's commit-msg hook) also installed a pre-push gate that blocked a push in a project with no prek config.
**Triage:** change — edits a script that installs git hooks and ships a release (2026-11-06).
**Track:** none (the mother has no lane).

### Story
As someone who installs the harness hooks in a project, I want the provenance hook always and the prek pre-push gate only where prek can run, so that `make install-hooks` never leaves a hook that fails every push.

### Acceptance criteria
- **AC1** Given a project with no prek config and no `origin/HEAD`, When `make install-hooks` runs, Then it exits 0, installs `commit-msg`, installs no `pre-push`, says why, and a real `git push` goes through; a second run changes nothing.
- **AC2** Given `prek.toml` or `.pre-commit-config.yaml`, Then the `pre-push` gate is installed, marked as ours, and still asks `branch-flow.py base` for the base (C-20).
- **AC3** Given the prek config is gone, Then a pre-push that an earlier `install-hooks` put there is removed; a pre-push someone else wrote is never touched.
- **AC4** Given a worktree, Then the hooks land in the common hooks dir.
- **AC5** Given the release, Then 0.5.6 in `VERSION` and `harness.json`, the Makefile line describes both hooks, a changelog fragment and a meta-improvement `applied` exist.
- **AC6** Given the changed files and commit messages, Then no client or company name appears.
