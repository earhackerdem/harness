---
date: 2026-10-08
status: open
---

`guard-git-add` false positives measured in C-02: (a) fires on a broad add aimed at ANOTHER directory (`git -C <dir>` or `cd` in the command) because it only reads this repo's startup snapshot; (b) fires on a heredoc that merely mentions the pattern (guard-commands already ignores heredoc/echo text; guard-git-add does not)

**Why it matters:** a guard that fires on the wrong repo or on prose teaches people to ignore it

**Status:** open
