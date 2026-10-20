# Exploration — C-06-claude-imports-agents

Date: 2026-10-08 · Explored by: Claude for Saúl Pérez (author)

## 2. Coverage
| AC | What exists | Verdict |
|---|---|---|
| AC1 | `CLAUDE.md:3-4` says "Read it first" in prose: Claude must choose to read `AGENTS.md`. Docs (2026-10-08): with a `CLAUDE.md` present Claude reads **only** `CLAUDE.md`; a `CLAUDE.md` that imports `AGENTS.md` loads both; native `AGENTS.md` reading needs v2.1.277+ and no `CLAUDE.md`/`CLAUDE.local.md` above. | 🟡 Partial: fix is one line |
| AC2 | `adopt.sh:51-66` appends prose blocks pointing to `docs/harness/AGENTS.md`; no import. Docs: `@path` imports are expanded inside `AGENTS.md` and nest from `CLAUDE.md`. | 🟡 Partial |
| AC3 | sync procedure | ✅ |

## 3. Looked useful and was not
- `CLAUDE.md` as a symlink to `AGENTS.md`: equivalent for Claude, but the Claude-only notes would move to `.claude/rules/` and Windows checkouts need symlinks enabled. The import is explicit and documented.
- Deleting `CLAUDE.md` to rely on native `AGENTS.md`: silent failure on older versions and whenever a `CLAUDE.local.md` appears.
- The reverse (CLAUDE.md as truth, AGENTS.md symlink): the other IDEs would read a vendor-named file; rejected.

## 5. Classification
**Configuration**. No questions.
