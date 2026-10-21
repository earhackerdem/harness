## Hook capabilities per IDE <a id="ides"></a>
- **Fact:** Claude Code only discovers skills in `.claude/skills/` and follows symlinks; Cursor reads `.agents/skills/`
  and `AGENTS.md` and has no pre-edit event; VS Code reads `.agents/skills/` with `chat.useAgentsMdFile` and accepts
  native hooks in Claude Code's format; Antigravity reads `.agents/skills/` and `.agents/rules/`, no hooks.
- **Source:** the Odoo harness's `docs/09-IDES.md` (checked the official docs on 2026-10-07) · **[VERIFIED by third parties]**,
  not re-verified here. **Review if:** any of the four ships new hooks.
