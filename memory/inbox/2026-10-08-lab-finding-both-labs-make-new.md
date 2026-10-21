---
date: 2026-10-08
status: done
---

Lab finding (both labs): `make new` copies the template's `VERSION` into the project (rsync has no exclude for it); both sessions left it untracked saying "it isn't mine". `VERSION` is template-only: exclude it in `new-project.sh` (the project's version lives in `harness.json → harness_version`)

**Why it matters:** an orphan file in every generated project

**Status:** ✅ done: C-07, generator excludes VERSION and CHANGELOG.md
