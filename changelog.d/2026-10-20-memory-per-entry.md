- 2026-10-20 · 0.4.0 · **Memory is one file per entry** (C-11, from GlobalHealth; Saúl Pérez chose the root fix
  over `merge=union`): `memory/inbox/`, `closed/`, `decisions/`, `research/` and `meta-improvements/` hold one file
  per record with a small frontmatter, and the changelog is built from `changelog.d/` fragments, so two branches that
  each add a record merge without conflicts. Indexes are printed, never committed: `make inbox`, `make closed` (the
  document a review prompt carries), `make changelog`; `make decision-next` gives the next `D<n>`, and
  `make memory-check` catches two branches that took the same one. Existing projects keep working on their old files
  (every reader parses both) until `make memory-migrate`, which moves every record verbatim and writes nothing if a
  single line of the old files would be lost; `make doctor` reminds them. Reproducible check in
  `changes/C-11-memory-per-entry/check.sh`: 35/35 here, 32 wrong against 0.3.3.
