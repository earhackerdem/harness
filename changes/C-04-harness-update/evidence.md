# Evidence — C-04-harness-update

Date: 2026-10-08 · Branch: `main` (no commits; no PR) · Executed by: Claude for Saúl Pérez (author)

## Automated tests
| Command | Result (numbers) | Errors in log | Skipped | Truly-green verdict |
|---|---|---|---|---|
| `make new` (development and content) → manifest | 91 then 92 owned files (after fixing the generator's `README.md` exclude, which also dropped `.agents/skills/README.md`), version 0.1.0; README, memory, harness.json not owned | 0 | 0 | ✅ |
| `make harness-status` on a fresh project, sha256 of every file before/after | identical: writes nothing | 0 | 0 | ✅ |
| Scenario v0.1.0 → v0.1.1 (hook changed, doc added, doc retired, rule added upstream; block filled and `worktrees.py` forked locally) | plan: update 2 · add 2 · remove 1 · forked 1 · up-to-date 87; after update: hook identical to upstream, `AGENTS.md` has the new rule **and** the project's block body, `docs/new.md` added, `docs/flavors.md` removed, fork kept, `harness_version` 0.1.1 in manifest and harness.json, doctor green | 0 | 0 | ✅ |
| Scenario v0.1.2 (fork changed upstream too) | `conflict 1`, kept local, exit 1 with the `diff` command; `FORCE=1` → overwritten, `scripts/worktrees.py.harness-bak` holds the local version | 0 | 0 | ✅ |
| Rules edited outside the context block | `AGENTS.md` listed as forked | 0 | 0 | ✅ |
| Adopt mode on a repo with its own `Makefile` and `AGENTS.md` | manifest 92 files: `harness.mk`, `docs/harness/*.md` owned; `AGENTS.md`, `Makefile` not owned; update via `make -f harness.mk harness-update` refreshed `docs/harness/AGENTS.md`, removed the retired doc, left the project's `Makefile` and `AGENTS.md` untouched | 0 | 0 | ✅ |
| `make doctor` + `make skills-check` ×3 | green; template VERSION 0.1.0; content projects: manifest present, 15 skills · 0 errors | 0 | 0 | ✅ |

## Red before green
Not applicable (no test runner in this repo; scenarios run by the orchestrator). Declared.

## Traceability AC → test
| AC | Test | Status |
|---|---|---|
| AC1 | make new/adopt manifests | ✅ |
| AC2 | scenario 0.1.1 (update + fork), 0.1.2 (conflict, FORCE) | ✅ |
| AC3 | scenario 0.1.1 (add, remove) | ✅ |
| AC4 | block preserved; outside-block edit → forked | ✅ |
| AC5 | status writes nothing; version rewritten; doctor shows VERSION; CHANGELOG exists | ✅ |
| AC6 | adopt scenario | ✅ |

## Cross regression
Generator fix (`--exclude '/README.md'`, `/harness.json`) verified by regenerating; doctor green in the generated
projects. Content projects received the script, scripts, Makefile, AGENTS.md and docs and got a manifest in `new` mode.

## Declared debt
- Exit code 1 on conflicts makes `make` print "Error 1": intended, but noisy; a project with a permanent fork gets exit 0.
- The adopt-appended `<!-- harness:rules -->` block is never rewritten (only points to `docs/harness/`).
- Not yet run against a real second version of the template: the scenarios used copies with synthetic edits.
