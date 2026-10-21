---
date: 2026-10-20
status: applied
---

[2026-10-20 · Applied 0.3.2] Browser without prompts, behind a fence (Saúl Pérez, from GlobalHealth): asking the
agent to explore in Chrome made no sense if every click or page needed his permission. He had approved the tools one
by one in `settings.local.json`, so each new tool (`javascript_tool`, `resize_window`) asked again. Now
`mcp__claude-in-chrome__*` is allowed in `.claude/settings.json` and `guard-browser.py` blocks navigation outside
local/dev hosts in both profiles, because the browser is the person's real one, with their open sessions. Facts in
`research.md#mcp-permissions`. Known limit: a link clicked on an allowed page, or `location` set from
javascript_tool, is not seen. VS Code and Cursor have their own tool names and do not get the fence yet.
