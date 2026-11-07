- 2026-11-06 · 0.5.7 · **The update declares its own flow** (C-28, asked by Saúl Pérez after two `harness-update` PRs whose commits read `Flow: unknown`).
  `scripts/harness-sync.py update` now ends by running the project's `stamp.py flow harness-update` (best effort: a failure or a project with no
  stamp hook loses only the label), so the commits of the update PR carry `Flow: harness-update`; `harness-status` writes nothing. `.PHONY`
  no longer lists `provenance` twice. Check: `changes/C-28-flujo-harness-update/check.sh`.
