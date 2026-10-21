## Permission rules and hooks for MCP tools <a id="mcp-permissions"></a>
- **Facts:** `mcp__<server>__*` in `permissions.allow` allows every tool of one MCP server (the bare `mcp__<server>` is
  listed too; unanchored globs such as `mcp__*` are skipped with a warning). Only `permissions.allow` is a documented
  location: a top-level `"allow"` key in a settings file has no documented effect. A PreToolUse hook that denies
  still blocks a tool that an allow rule permits; a hook that times out does not block. A hook `matcher` made only of
  letters, digits, `_`, `-` and `|` is an exact list of tool names (`mcp__claude-in-chrome__navigate|…`).
- **Source:** https://code.claude.com/docs/en/permissions.md (MCP section; "Extend permissions with hooks"),
  https://code.claude.com/docs/en/hooks.md (matcher patterns), https://code.claude.com/docs/en/settings.md ·
  consulted 2026-10-20 · **[VERIFIED]** on the docs. **Review if:** the permission or hook schema changes.
