## Lab 2026-10-08: the same blog increment with the harness alone and with harness + OpenSpec <a id="lab-blog"></a>
- **Setup:** two projects from `make new FLAVOR=development` in `~/projects/personal/lab/` (`blog-harness`,
  `blog-openspec` + `openspec init` 1.14.1 for claude/cursor/copilot), profile `supervised`, same prompt (blog with
  authors, posts, categories, tags, comments, likes; first increment authors + posts; stack fixed to Python stdlib:
  sqlite3, http.server, unittest; NFR budget 50 ms at 10k posts, suite < 5 s). Driven headless (`claude -p`, two
  turns per lab: plan, then "plan approved" + execute) by Claude as operator; initial commit made by the operator.
  Measured on the headless JSON, git and the test suites, 2026-10-08 · **[VERIFIED]**.

| | blog-harness | blog-openspec |
|---|---|---|
| Phase 1 (brief, tech brief, change planned) | 7.0 min · 52 turns · $2.10 | 7.3 min · 39 turns · $1.97 |
| Phase 2 (approve + execute) | 4.9 min · 20 turns · $7.71 | 7.4 min · 38 turns · $7.68 |
| Code written before approval | none | none |
| Behaviour contract | 11 AC (Given/When/Then, concrete payloads) in `story.md` | 3 delta specs, 20 requirements, 26 scenarios; `openspec validate --strict` ✓ |
| Tests · suite time | 17 · 1.4 s (3.12) / 1.7 s (3.9) | 30 · 1.6 s (3.12) / 1.65 s (3.9) |
| Red → green by git | 3 `test:` commits, 3 `feat:`; `tdd-check` ✓ | 6 `test:` commits, 5 `feat:`; `tdd-check` ✓ |
| Latency p95 at 10k posts (budget 50 ms) | 12.45 ms (list; no index on created_at) | 0.61 ms; mutation check against an impossible budget fails 5/5 |
| Honest exceptions in evidence | shutdown poll fix inside a `test:` commit | 5/26 scenarios already green before their group, listed one by one |
| Self-found defects | 500 on huge ints; stdlib HTML error pages on HEAD/malformed line | 413 before reading the body broke the connection (fixed by tests); 500 on huge offset |
| Harness friction found | Makefile not extensible; `VERSION` copied to the project | same two + bridge `plan.md` for the gate; `skills-check` red on OpenSpec's real skill folders; `guard-git-add` regex bug; implementer wrote via heredoc |

- **Reading:** both runs followed the cycle without a human watching: gate respected, pagination added with a
  measurement in both, Python 3.9+ amendment recorded as D4 revising D2 in both. Costs are the same within noise.
  OpenSpec's run produced a finer behaviour contract (26 scenarios vs 11 AC) and more tests for the same scope, and
  its validator passed; the harness-alone run was faster in execution and its plan's Interface contract was richer
  (SQL schema, HTTP table with error codes). Neither layer caused a process failure; the failures were **ours**:
  the commit-guard regex, the heredoc hole, the non-extensible Makefile, `VERSION` leaking into projects, and the
  gate needing a bridge file under OpenSpec. The OpenSpec session bridged the gate by itself and proposed the fix.
- **Not measured:** review (`/epe-4-review`) and archive (`openspec archive` vs `/epe-6-archive`), the next three
  increments, and a human in the terminal instead of a headless operator.
