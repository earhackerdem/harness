---
id: D8
date: 2026-10-08
status: accepted
---

## D8 — The publishable harness is this repo, under the personal earhackerdem brand; the branded copy is retired
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez («cambio de opinión, me sirve más a mí para mi marca personal el harness» — "I changed my mind, the harness is more useful to me for my personal brand")
- **Decision:** there is no employer-branded harness. This repo (`~/projects/personal/harness`) is at once the mother template for
  Saúl's projects and **the harness that gets published** as a brand-authority piece for earhackerdem, with development
  and content flavors and the `make new` generator. The branded copy (generated today, 0 commits, 0 remotes) is deleted;
  its decisions D2-D3 (what it is and is not; domain-free) are absorbed here.
- **Why:** with all four projects personal, keeping a separate development-flavor copy only duplicated maintenance
  (that was D7's problem). Whoever wants development only runs `make new FLAVOR=development`.
- **What it is / what it is not:** a downloadable base with memory in the repo, an EPE cycle with a human gate,
  deterministic profiles and hooks, multi-IDE, domain-free (stack specifics go in `harness.json` and in each project's
  skills). It is not an SDD framework (it combines with OpenSpec or whatever the team uses) and carries no employer or
  client material.
- **Pending:** publication language (see `inbox.md`) and, with Saúl's explicit authorization, the GitHub repo name and
  license.
- **Update 2026-10-20:** Saúl Pérez authorized the repo: `earhackerdem/harness`, private for now. Still pending: the
  license and the switch to public.
