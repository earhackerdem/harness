## C-29: the harness runs in Antigravity, hooks and agents included

**Origin:** Saúl Pérez (author), 2026-11-07: the process architect works in Antigravity and wants the whole harness (skills, hooks, subagents, worktrees) usable there on equal terms; `docs/ides.md` said Antigravity had no hooks and no agents.
**Triage:** change — touches the hook layer and the per-IDE docs, ships a release (2026-11-07).
**Track:** none (the mother has no lane).

### Story
As someone who works in Antigravity, I want the plan gate, the terminal guard, the tester/implementer barrier, the session context and the journal reminder to run there as they do in Claude Code, so that the supervised profile protects me in either tool.

### Acceptance criteria
- **AC1** Given a project, When `make antigravity` runs, Then `.agents/hooks.json` has one adapter command per event, relative to `.agents/` (where Antigravity runs it), and `.agents/agents/` has each `.claude/agents/` agent with its tools translated (a tester has a shell and `write_file`, a read-only agent has neither); `make antigravity CHECK=1` says when they are stale.
- **AC2** Given the supervised profile and payloads as `agy` sends them, When a command is a force push or a code file is written or edited without an approved plan, Then the answer is `deny`; the same calls with the plan approved, or outside `code`, are `allow`.
- **AC3** Given any failure (garbage on stdin, a hook that exits non-zero or prints text), Then the adapter exits 0 and prints a valid `allow`: Antigravity fails closed on anything else.
- **AC4** Given the session starts, Then the profile reaches the model (`injectSteps`); Given the autonomous profile warns after a tool call, Then the warning reaches the model once, at the next `PreInvocation`.
- **AC5** Given a subagent call, Then the adapter writes the role from `TypeName` in front of the prompt (replacing a forged one) and the child's hooks read it back from the system message in its transcript, so `guard-tests` blocks a tester on implementation and a marker written by the model is not a role.
- **AC6** Given `Stop`, Then the journal reminder fires only for the main conversation when it is fully idle, never inside a subagent.
- **AC7** Given `docs/ides.md` and `memory/research/antigravity-hooks-medido.md`, Then the table says what is enforced, what differs and what was measured only in the CLI.
- **AC8** Given the release, Then 0.5.8, a changelog fragment, a meta-improvement `applied`, a journal entry; and no client or company name in the changed files.
