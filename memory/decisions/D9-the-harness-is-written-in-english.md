---
id: D9
date: 2026-10-08
status: accepted
---

## D9 — The harness is written in English, including identifiers
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez ("lo prefiero en inglés aun si mi audiencia es en español" — "I prefer it in English even if my audience is Spanish-speaking")
- **Decision:** the whole repo is in English: prose, paths (`memory/`, `changes/`, `story.md`…), `harness.json` keys, skill and agent names, profile variables (`PROFILE=supervised|autonomous`), Makefile targets, hook messages and markers (`Status: APPROVED`, `NO-CLOSED:`). The two content projects generated earlier (marca-earhackerdem, curso-procesos-devs) keep their prose in Spanish on top of the English structure: their audience is Spanish-speaking; the harness's audience is global.
- **Why:** the harness is a brand-authority piece for an audience Saúl does not control, and the ecosystem it competes in (agentskills.io, Anthropic skills, OpenSpec) is in English. Half-translated products with Spanish identifiers look unfinished. Two parallel languages were rejected: every change would be duplicated and one copy would end up lying.
- **Cost accepted:** ~88 files translated in one pass; terminology fixed in a glossary; Spanish keeps living only in generated projects' memory and content.
