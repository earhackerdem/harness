# Exploration — C-37 (2026-12-30)

| AC | State | Evidence |
|---|---|---|
| AC1, AC2 | ❌ new | `.claude/hooks/profile.py:62-63` already prints the lane's line; nothing about the database |
| AC3 | ❌ new | `gate-plan.py` has no notion of migrations; `_config.change_base` gives the base branch under `branch_flow` |
| AC4 | 🟡 partial | `guard-commands.py` already blocks destructive commands and `blocked_commands`; none of these by default |
| AC5 | 🟡 partial | `_config.load` keeps the stricter value from the SessionStart snapshot for some keys |
| AC6 | ❌ new | no rule about migrations in `epe-1…4` (grep 2026-12-30) |
