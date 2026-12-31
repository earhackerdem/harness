---
date: 2026-12-30
status: open
---
`changes/C-23-esfuerzo/check.sh:231` asserts `epe-4-review` is untouched against `origin/main`, so `make checks` fails on
every later branch that edits that skill. The assertion belongs to C-23's own branch; scope it or drop it.
