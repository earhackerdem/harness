---
date: 2026-11-02
state: deferred
anchor: journal: 2026-11-02 · C-19: an optional model profile, a Haiku agent for clicks, the turn rule and the cost per run
---
C-19 review: `browser-runner` keeps `Bash`, so it can still write anywhere through the shell (`sed -i`, `>`), and a page it reads in the person's real Chrome could steer it

**Verdict and why:** deferred. Its `Write` is now fenced by `guard-tests.py` (only `<change>/validation/` or outside the project),
which is what C-19 could gate. Writes through Bash are the declared limit of every edit hook (CLAUDE.md § Known limit of the edit
hooks), and it needs Bash to run the project's Playwright `Run:` command. Navigation stays fenced by `guard-browser.py`, with its
own declared limit (a clicked link, `javascript_tool`). Reopen if a run shows it writing outside `validation/` through Bash, or
when a Bash-write gate exists for any role.

**Update, C-35 (2026-12-21):** a Bash-write gate now exists for the tester and implementer roles (`guard-commands`:
redirections, `perl -i`, inline interpreter code, `git apply`, `git checkout|restore` from another ref), and git is the
net for every role (`pre-commit`, `harness-gates` in CI). `browser-runner`'s own shell writes are still not fenced by
path, so the verdict stays deferred; reopen if a run shows it writing outside `validation/`.
