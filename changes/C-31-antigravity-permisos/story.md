# C-31 — antigravity-permisos

Saúl Pérez asked for the equivalent of Claude's `settings.json` permissions in Antigravity so the architect is not asked for every `just`/`make`. Antigravity keeps those rules outside the repo (IDE: `~/.gemini/config/config.json`; CLI: `~/.gemini/antigravity-cli/settings.json`), so `make antigravity-permisos` translates `.claude/settings.json` and merges (dry run; `APPLY=1` writes, with backup). Check: `check.sh`.
