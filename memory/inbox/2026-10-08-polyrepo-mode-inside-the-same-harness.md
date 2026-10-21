---
date: 2026-10-08
status: open
---

Polyrepo mode inside the same harness (not a second harness): `make adopt` driven by a repo list + `make sync` to push layer updates to N repos without drift (the layer has no version today: `harness.json` could carry `harness_version`); a hub repo for the product layer and cross-repo decisions; cross-repo changes (story in the hub, one PR per repo linked). Asked by Saúl after seeing a 40-repo team evaluate Outline/GitBook/Backstage as a docs hub with MCP

**Why it matters:** distribution and cross-repo memory are the only things that differ between mono and polyrepo; `make harness-update` per repo exists since C-04; what is left is the repo list, the hub and cross-repo changes

**Status:** open
