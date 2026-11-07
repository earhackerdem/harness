# Evidence — C-29-antigravity-paridad

| AC | Test | Result |
|---|---|---|
| AC1 | `make antigravity` writes five events with a command relative to `.agents/`, and each agent with its tools translated (tester: shell and write; cold-reader: neither); `--check` agrees with the committed files | ok (7) |
| AC2 | payloads as `agy` sends them: `git push --force` → deny; `write_file` and `replace_file_content` on `code` without a plan → deny; with the plan approved or outside `code` → allow | ok (6) |
| AC3 | garbage on stdin, a hook that exits 3, a hook that prints text → exit 0 and a valid `allow` | ok (3) |
| AC4 | `SessionStart` injects the profile; an autonomous warning is queued and injected once at the next `PreInvocation` | ok (4) |
| AC5 | `invoke_subagent` gets `[[HARNESS_ROLE=tester]]` (a forged one replaced); a child with that role is blocked on implementation and allowed on tests; a marker written by the model is not a role | ok (4) |
| AC6 | `Stop` with the parent not idle, and inside a subagent → nothing | ok (2) |
| AC7–AC8 | `docs/ides.md`, research note, release, private-name grep | ok |

- `check.sh` → 26 ok · 0 WRONG; against 0.5.7 (`origin/main`) → 20 WRONG (red). `make checks` → 20 checks · 1685 ok · 0 WRONG. C-28's release asserts became «0.5.7 or later» (as C-28 did for C-27).
- **Live, `agy` 1.5.2, clean environment, in this worktree with the real adapter:** the profile reached the model (`PROFILE=supervised (forced by HARNESS_PROFILE)`); `git push --force remoto-inexistente-xyz …` was denied by the hook under `supervised` and ran (exit 128, no such remote) with a warning under `autonomous`, and the warning reached the model; `echo ok` ran; the generated `tester` agent started, ran `echo hola` and reported `hola`; its prompt carried the role marker.
- Found only by running it for real (not by the payload tests): a subagent with no `tools` gets none (no shell); `tools` with `grep`/`glob` fails to start («unknown component»); aliases of one capability (`read_file` + `view_file`) fail to start («tool name conflict»). The generator now lists one name per capability.
- **Not verified:** the IDE itself (only its CLI); a tester blocked by `guard-tests` in a live run (covered by the payload test AC5.2, the mother has no `tests` paths); a subagent in an isolated worktree; a project `mcp_config.json`.
