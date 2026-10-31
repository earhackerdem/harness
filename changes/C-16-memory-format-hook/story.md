## C-16: a memory entry with a broken frontmatter is caught when it is written, not when someone runs memory-check

**Origin:** odoo-harness (DIC Consultores), 2026-10-31. Another session's PR (#28) only found, at merge time and through `make
memory-check`, that two of its inbox notes had no frontmatter, and fixed them in an extra commit; `main` still carries five more
written in earlier sessions: no frontmatter, `status: pendiente` (Spanish), `state: open` (the key of `closed/`, in an inbox note).
`doctor` lists them as ⚠️ and nobody reads past its last line. Saúl Pérez (architect): «el otro agente me informó de errores en el
formato de las memorias, revisa si eso se puede solucionar con un hook». The rules already exist (`_memory.problems`); what is
missing is a gate at the moment of writing. AGENTS.md: «a rule that gets skipped isn't fixed by writing it again: it's fixed with
a gate».
**Triage:** change, bounded: `_memory.py` (one entry's problems, with the fix), `lint.py` (after each edit), `check-journal.py`
(at the close, whatever wrote the file), docs, a check. No new hook registration: both hooks are already wired in Claude Code and
VS Code.

### Story
As the person who reads a project's memory, I want an entry with a broken frontmatter to be refused while the agent is still
writing it, and the close of the session to catch what was written through the shell, so that the inbox, the verdicts and the
meta-improvements stay parseable by `make inbox`, `make closed` and `doctor` without an extra commit at merge time.

### Acceptance criteria
**AC1 — Refused at write time, with the fix.** Given an Edit/Write of `memory/inbox/2026-10-31-x.md` with no frontmatter, with
`status: pendiente`, with `state: open`, or without `date:`, When `lint.py` runs after the edit, Then it exits 2 and its message
names the file, the problem and the allowed values; for a missing frontmatter it shows the block to paste, and for `state:` in an
inbox note (or `status:` in a verdict) it names the key that folder uses.
**AC2 — Only entries.** Given a valid entry, a folder's `README.md`, a `memory/journal/` entry, a `memory/research/` note, a
decision without `date:`, or a markdown file outside `memory/`, When `lint.py` runs, Then it exits 0 and says nothing.
**AC3 — At the close, whatever wrote it.** Given a session whose branch (against its base) or working tree (untracked included)
has a memory entry with a problem, however it was written, When the Stop hook runs, Then it blocks once, listing each file with its
problem; the next Stop lets it through; an entry with a problem the branch did not touch (one already on the base) does not
block; a clean tree does not block; with no transcript the check still runs.
**AC4 — One source for the rules.** Given the same broken entry, When `doctor`/`memory-check` (`_memory.problems`) and the hooks
judge it, Then the messages come from the same function; the existing C-11 and C-15 checks still pass.
**AC5 — Written where people read it.** Given CLAUDE.md's hook table, `docs/memory.md` and `memory/README.md` (and its seed),
When someone reads what checks a memory entry, Then each says it is checked after each edit and at the close.
