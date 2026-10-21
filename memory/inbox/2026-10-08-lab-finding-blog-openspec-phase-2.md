---
date: 2026-10-08
status: done
---

Lab finding (blog-openspec, phase 2), a real bug: `guard-git-add.py:15` `COMMIT_ALL` = `git\s+commit\s+.*(?<!-)-[a-zA-Z]*a[a-zA-Z]*\b` matches any `-word` containing an `a` after `git commit`, including inside `-m "feat(add-authors…)"`, so selective commits are blocked as if they were `commit -a`. Fix: parse argv with `shlex`, look at flags only, stop at `-m`/`-F` values; same treatment for `BROAD_ADD` text inside heredocs/`-m` (three false positives measured today in this session too)

**Why it matters:** the lab session had to work around it with `git commit -F <file>`; a guard that bites on commit messages gets disabled

**Status:** ✅ done: C-07, shlex parsing, heredocs dropped, `-C`/`cd` honoured
