# Exploration — C-07-lab-fixes

Date: 2026-10-09 · Explored by: Claude for Saúl Pérez (author)

## 2. Coverage
| AC | What exists | Verdict |
|---|---|---|
| AC1 | `guard-git-add.py:14-15` (before): two regexes over the raw command; `COMMIT_ALL` matched any `-word` with an `a`; no heredoc stripping (guard-commands has `HEREDOC`); no `-C` awareness. Measured false positives: 4 in this session (the old hook even blocked the first attempt to write its own replacement), 1 in the lab. | 🟡 rewrite the matcher |
| AC2 | `guard-commands.py` strips heredocs and splits segments (`segments()`); `_harness.role()` exists (C-02); `_config.is_test/is_code`. Lab: one implementer wrote through a heredoc, hooks saw nothing. | 🟡 one more rule, role-conditional |
| AC3 | `tdd-check.py` finds the newest `test:` commit and diffs test paths; tasks tags `test→impl` exist (C-02 template). Lab: two OpenSpec runs did one red for everything. | 🟡 count reds vs groups |
| AC4 | `gate-plan.py` hard-coded `plan.md`. Lab: the OpenSpec session created a bridge `plan.md` and proposed this. | 🟡 one config key |
| AC5 | `skills-check.py` errored on any real folder in `.claude/skills`; Makefile had no include; `new-project.sh` rsync excludes did not cover `VERSION`/`CHANGELOG.md` (lab: both sessions reported the orphan). | 🟡 |

## 3. Looked useful and was not
- Parsing Bash fully: impossible in general; `shlex` plus segment splitting plus heredoc stripping covers the measured cases and keeps "exit 0 on error".
- Blocking all shell writes for everyone: too broad; the hole matters only inside a role.

## 5. Classification
**Extension**. No questions.
