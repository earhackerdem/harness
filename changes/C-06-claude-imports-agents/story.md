## C-06: CLAUDE.md imports AGENTS.md instead of asking Claude to read it

**Origin:** Saúl Pérez (author), 2026-10-08: "Claude already reads AGENTS.md; AGENTS.md as the single source with CLAUDE.md as a symlink, or the reverse?" Verified in code.claude.com/docs/en/memory; recommendation accepted ("sigamos tu recomendación").

**Triage:** change — touches a rule file in the harness layer, adopt, docs and a decision (2026-10-08)

### Story

As a Claude Code user of any project with this harness,
I want the rules in `AGENTS.md` to be loaded at every start without anyone remembering to read them,
so that the single source of rules is really the one Claude works with, on every Claude Code version, with or without a `CLAUDE.local.md`.

### Acceptance criteria

**AC1 — The import, not a reminder**
Given the template and the generated projects,
When Claude Code starts,
Then `CLAUDE.md` begins with `@AGENTS.md` (an import the docs define) and keeps only Claude-specific notes after it; `AGENTS.md` stays the single source.

**AC2 — Adopt mode imports the full rules**
Given a repo adopted with its own `AGENTS.md` and `CLAUDE.md`,
When the marked blocks are appended,
Then the `AGENTS.md` block ends with `@docs/harness/AGENTS.md` and the `CLAUDE.md` block starts with `@AGENTS.md`, so Claude loads the full rules through the chain; the other IDEs still see the links as prose.

**AC3 — Green and synced**
Given the three repos,
When doctor and skills-check run,
Then green, and the content projects carry the same `CLAUDE.md` head.
