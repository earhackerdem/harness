# Evidence — C-20-flujo-dev-staging-main

Gate: `bash changes/C-20-flujo-dev-staging-main/check.sh .` on `/bin/bash` 3.2.57, python 3.9.6, macOS (2026-11-02).
Temporary repos with a local bare `origin` and a fake `gh`: no network, nothing real touched.

## Red → green
| Commit | What | Result |
|---|---|---|
| 1b8de10 `test(C-20)` | validation cases, all `pending` | `make validation-check STAGE=cases` → 43 cases over 8 criteria |
| 8665ee9 `test(C-20)` | the check, red on 0.4.7 | **91 WRONG / 21 ok** against `origin/main` (b50fd61), re-measured by the review; the ok ones are negatives that pass vacuously without the script («no PR opened», «passes»). The first count written here, 88/24, was a run against this worktree with part of the code in place |
| a later `test(C-20)` | the check's own fixes: hooks imported without stdin (`check-journal` ran `main()` at import and waited), a dirty file that does not break `harness.json`, a two-line ✗, the zombie regression | — |
| 52af3d9 `improve(C-20)` | `_config`, `branch-flow.py`, make, check-prs, helpers | 98 ok, the rest docs |
| f68e87a `docs(C-20)` | skills, doc, research, citers, version | **113 ok / 0 WRONG** |
| 63e8929 `test` → f24a372 `fix` | the review's first confirmed finding, the make recipe running backticks | 1 WRONG → 114 ok |
| b799765 `test` → c6d66a2 `fix` | the review's other confirmed findings | **27 WRONG** → **143 ok / 0 WRONG** |
| c0ebcee `test` → f93f428 `improve` | a `gitflow` model, when Saúl Pérez pointed at Atlassian's tutorial | **66 WRONG** → 219 ok, then retired |
| 7ddf79f `test` → 715635e `improve` | Saúl's decision: one flow, the best of Gitflow; the model retired, its test replaced | **9 WRONG** → **187 ok / 0 WRONG** |
| f6a00c0 `test` → 629a0ad `fix` | the last pass (one validator) | **9 WRONG** → **202 ok / 0 WRONG** |

## Per criterion
| AC | Check lines | Status |
|---|---|---|
| AC1 | 18: no flow → `main` and exit 2 ×4, `--flow-only`, `make flow` on the mother; fixture `20.0` / `main`; five broken configs named; guard still blocks | ✅ |
| AC2 | 12: four pushes blocked (incl. `refs/heads/stage`), four pass (incl. `feat/stage`, `2000`), autonomous warns, `orchestrate.sh deny`, `_config.load` | ✅ |
| AC3 | 16: pending validation, green with body, failing check, wrong SHA, dirty, existing PR, dry run, `checks` absent / `[]`, nothing to promote, squash drift refused | ✅ |
| AC4 | 9: no / blank `ACCEPTED_BY`, release body, hostile name literal, no fragment, hotfix not back-merged | ✅ |
| AC5 | 14: hotfix branch (SHA, no upstream, current, base), existing / bad slug / dirty, drift 1+1, backmerge with one open, two opened, clean, nothing to do, squash | ✅ |
| AC6 | 9: ✗ change on main, ✗ hotfix on dev, promotions named, moved head, behind vs base, no false ✗, no Tested SHA, no flow as today, no `gh` | ✅ |
| AC7 | 15: worktree base, tdd-check since, check-journal entries, worktrees + session-guard zombie, no-flow zombie and since, skills and brief, install-hooks, promote skill, autopilot «never» | ✅ |
| AC8 | 12: doc, research sources, stdlib + 3.8 grammar, bash 3.2, AGENTS.md, skills README, epe-cycle, `_config`, 0.4.9, fragment, meta, Makefile | ✅ |
| AC9 | 13: the one flow, `base` per name, a Gitflow shape refused, no model in `flow()` or the code, `release/*` no stage, the three names pushed | ✅ |
| AC10 | 11: no promotion with a hotfix nobody got, with staging only, `backmerge` opens the missing one, both merged runs | ✅ |
| AC11 | 28: where the version comes from and in what order, annotated at main's SHA, refusals, prerelease, floating and local tags, hook, message | ✅ |
| AC12 | 7: the doc, the skill, the research, AGENTS.md; `validation/names.txt`: 0 in the diff, the tree and the PR, **3 in the branch's history** (escalated) | 🟡 |

The real pass, in the mother (no `branch_flow`): `base` → `main`, `base --ref` → `origin/main`, `make flow` → exit 2 saying so,
`make check-prs` → «nothing to flag» against GitHub, `worktrees.py` → base `origin/main`, nothing marked as zombie
(`validation/check.txt`, end).

Other checks at 715635e: C-10 11, C-11 35, C-12 9, C-13 6, C-14 24, C-15 22, C-16 38, C-17 212, C-18 144 ok, 0 WRONG each, and
C-10…C-18 re-run on the closing commit (see the PR comment); `scripts/doctor.sh` «everything checks out»; `skills-check.py` 19
skills, 0 errors; `make validation-check` ready.

## Adversarial review (one round, three finders, the agent as gate by delegation)
Lenses: correctness/tests, house style/portability/security, criteria/substance; `make closed` pasted in each brief. 42 raw
findings, ~33 after dedupe, none high after validation (the correctness finder's «high», OpenSpec archives skipping the gate, was
reproduced and is fixed). Each confirmed one got a red line first (63e8929, b799765), then the fix (f24a372, c6d66a2).
- **medium** · `make promote` pasted ACCEPTED_BY/VERSION into the shell line (backticks ran, a quote broke out); an exported
  ACCEPTED_BY counted as an acceptance → through the environment, and only from make's command line.
- **medium** · the gate's `checks` came from the main checkout's working tree, not the tested SHA → `git show <sha>:harness.json`.
- **medium** · OpenSpec `archive/<date>-<id>` collapsed into one folder without `validation.md` and passed; `./changes/` and a
  run from a subfolder saw no folder at all → own folder, `normpath`, `:(top)`.
- **medium** · a typo in an old change folder (validation older than C-18) blocked every promotion; a new folder without
  `validation.md` passed → only folders the promotion brings are gated, and those need one or `Validation: none — <reason>`.
- **medium** · zombies: stage branches and branches fresh from main showed as zombies after a back-merge; a failed first-parent
  walk made any branch a zombie → one rule in `_config.merged_into`: protected/stage never, any tip on a stage's first-parent
  line LIVE, a git failure LIVE.
- **medium** · the Tested SHA was only a warning → the body gives `gh pr merge --match-head-commit <sha>`; the doc asks for
  «restrict deletions» (auto-delete would delete the stage branch a promotion comes from; `promote` warns) and stale-approval
  rules.
- **medium** · a back-merge PR whose head is `main` cannot take a conflict fix → its own `backmerge/<stage>-<sha7>` branch.
- **medium** · `check-prs`: dev → main got «--base dev»; stage → dev and back-merges were «behind»; promotions were
  «collisions» → each kind named, no false «behind», flow PRs out of collisions.
- **medium** · `base` without a flow printed a made-up `main` → the default branch that exists, or nothing.
- **medium** · AGENTS.md map lines, `docs/epe-cycle.md`'s anchor and C-18's version check collided with C-19 → map lines
  reverted (closed), paragraph moved, C-19's check text taken verbatim.
- **low** · `+stage` force push allowed; `"x "` duplicate and non-branch names accepted; `gh` missing found after the suites;
  `check-journal`'s new import outside a try; advice «squash» while a back-merge was half merged; vacuous regexes and
  validation cases that named commands the check never ran; red numbers wrong; doc: GitHub-only, changelog under the flow,
  Odoo.sh drag-and-drop, «same tree» not «same SHA», dead research link in projects, nested client repos → fixed.
- **deferred** (memory/closed/): the map lines; `checks` weakened by a change in the range; `doctor` and the dev-branch
  warning; nested client repos (inbox). **rejected**: Spanish identifiers in `check-prs.py` (the file's own language).
A single round does not prove there is nothing; it proves that round did not see it.

## Last pass, after Saúl Pérez's decision (one validator, over `be99418..HEAD`)
One validator, because the net change is small once the retired model is out. 11 findings plus 2 suspected.
- **Held up:** three whole cycles with merge commits never misfire the mandatory back-merge; a squash or a revert always has a
  named way out; the quotes match the page; no leftovers of the model.
- **Fixed, red first (f6a00c0 → 629a0ad):** `make tag` tagged below the last version from a stale fragment or file; a prerelease
  in a fragment tagged the final version; a floating `v1` or a local-only tag read as «nothing to tag»; a local pre-push hook read
  as a remote refusal; a `#` line lost from the message; `promote` took any `VERSION`; five check lines a mutant passed; the
  doc on linear history and on repeating `VERSION=`.
- **Reworded:** AC9 on `release/*` (the default list holds it, as before C-20).
- **Deferred, one line each:** the notes of `v1.0.0` after `v1.0.0-rc1` hold only what came since the rc; `orchestrate.sh deny` reads
  the raw `protected_branches` and `_config` the defaults, as before C-20.
- **Escalated to Saúl Pérez:** a folder name from a client-repos directory is in the history of this public branch (c6d66a2, 4715ea2),
  not in the tree. See `story.md § Notes`.

## Found on the way
- **`worktrees.py` and `session-guard.py` never marked a zombie.** Both asked for «commits of the branch not in base > 0» AND
  «the branch is an ancestor of base», which cannot hold together; a branch merged with a merge commit stayed «unmerged branch»
  (reproduced in the check before the fix, on `main` without a flow). Now: an ancestor of base whose tip is not on base's
  first-parent line (a fresh branch's tip is; a fast-forward or a squash stays LIVE: when in doubt, LIVE).
- `check-journal.py` ran `main()` at import time; it now has the `__main__` guard, so its helpers can be imported (the check does).

## Declared
- The promotion gate runs the project's `checks` in the person's checkout at the tested SHA, not in a fresh worktree (that one
  would lack `.env`, venvs, Docker); it proves they passed there.
- Acceptance in staging is a name passed explicitly; nothing proves the person looked. The tested SHA in the body and
  `check-prs` make a moved head visible, not impossible to merge; server-side protection is the remote's (doc § adoption).
- Linux and WSL were not run here; the script uses git and python's stdlib only, and the check needs no GNU tools.
- Shell writes: one `python3` replace in `validation.md` during the cases (Expected cells given an exact datum) instead of Edit.
  Every other repo file went through Edit/Write.
- One `branch_flow` is one repo: odoo-harness's nested client repos (`sh_repos/<client>/`) are not served from the parent
  (inbox). The recipes are GitHub-only.
