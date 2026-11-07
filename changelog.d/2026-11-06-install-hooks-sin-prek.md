- 2026-11-06 · 0.5.6 · **`make install-hooks` no longer breaks the push** (C-27, found bringing 0.5.5 into a project with no prek config). The script
  installed a `pre-push` gate that runs `uvx prek …`, which fails every push without `prek.toml` or `.pre-commit-config.yaml`; and it aborted before
  installing anything when `origin/HEAD` was missing. Now: `commit-msg` (provenance trailers) always; `pre-push` only with a prek config; a gate an
  earlier run installed is removed when there is no config, a pre-push someone else wrote is never touched; the hooks go to the common dir, so
  worktrees work. Check: `changes/C-27-install-hooks-sin-prek/check.sh`.
