---
date: 2026-11-02
state: deferred
anchor: journal: 2026-11-02 · C-19: an optional model profile, a Haiku agent for clicks, the turn rule and the cost per run
---
C-19 review: `model-profile.py` does not follow the documented cases where Claude Code keeps `settings.local.json` next to `.claude/settings.json` instead of at the repository root (outside git, root = home folder, Windows, ownership mismatch), and a kill mid-write can leave a `.claude/.settings.local.*.json` temp file behind

**Verdict and why:** deferred. Outside git it already uses the folder itself; a session started at the repository root (how the
harness is used) reads the same file either way; Windows native is not a harness platform (WSL is). The temp file is a
`mkstemp` + `os.replace` leftover only on SIGKILL, never a half-written settings file; Python exceptions clean it up. Reopen if
someone runs the harness from a subdirectory of a home-rooted repo, or reports a leftover temp file.
