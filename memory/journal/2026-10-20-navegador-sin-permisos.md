# 2026-10-20 — Browser tools without prompts, behind a fence (0.3.2)

**Who:** Saúl Pérez (author) with Claude, from GlobalHealth.

## Intent
Saúl Pérez had to approve the Chrome MCP tools by hand during the exploratory pass. He asked to add the permission:
asking the agent to test in Chrome makes no sense if he has to approve every click or page.

## What was done
- Cause: his approvals were in `settings.local.json` one tool at a time, so every new tool asked again. The same file
  had a top-level `"allow"` outside `"permissions"`, which has no documented effect. That was reported to him: the
  file is personal and git ignores it.
- `.claude/settings.json`: `mcp__claude-in-chrome__*` in `permissions.allow`, the documented rule for every tool of
  one server.
- `guard-browser.py`, PreToolUse on `navigate` and `browser_batch`: navigation only to localhost, 127.0.0.1, [::1],
  `*.localhost`, `*.test` and `harness.json → browser_hosts`. It blocks in both profiles, because with the tool
  allowed, a warning would be no gate at all. A hook deny beats an allow rule (`research.md#mcp-permissions`).
- `_config.py` documents and defaults `browser_hosts`; CLAUDE.md lists the hook.

## Verification
Payloads (blocks / passes): localhost:8000, 127.0.0.1, [::1], app.localhost and "back" pass. mail.google.com,
`localhost.evil.com` and `localhost@evil.com` are blocked. A batch that is all local passes; a batch with one
external navigate is blocked. Tools without a URL pass. `browser_hosts`: an exact host and a ".domain" with its
subdomains pass; `evil-staging.example.com`, the bare parent domain and `xdev.` are blocked. settings.json is valid
JSON, `make doctor` is clean, `skills-check` 16/0.

## Declared debt
- The fence does not see a link clicked on an allowed page, nor `location` set from `javascript_tool`.
- VS Code and Cursor name the tools differently: they get no fence and no allow rule yet.
