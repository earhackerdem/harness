# Exploration: C-39 (written after the first review, which found it missing)

| AC | Before this change |
|---|---|
| AC1, AC2 | ❌ no rule on `pkill`, `killall` or `kill` in `guard-commands.py` of `main` |
| AC3 | ✅ `main` blocks these (`_fed`, `CLEARS_AGENT`) |
| AC4 | ❌ `CLEARS_AGENT` missed both forms |
| AC5 | ❌ `docs/database-stage.md` did not name them |
