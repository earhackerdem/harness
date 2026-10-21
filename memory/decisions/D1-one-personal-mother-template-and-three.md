---
id: D1
date: 2026-10-08
status: revised
---

## D1 — One personal mother template and three projects generated from it
- **Status:** Revised · 2026-10-08 (same day; see D8: the branded development copy is retired and this repo becomes the publishable harness) · decided by: Saúl Pérez (author)
- **Decision:** `~/projects/personal/harness/` is the mother template (personal, earhackerdem@gmail.com) and generates
  three projects with `make new`: a development-flavor copy to be published under an employer's brand (retired by
  D8), `~/projects/personal/marca-earhackerdem/` (content, personal) and `~/projects/personal/curso-procesos-devs/`
  (content, personal).
- **Why:** `~/projects` already separates repos by owner (employers, clients, personal) and the git remotes confirm
  it. Saúl asked that only the development harness carry the employer's brand; the other two are personal and not
  tied to it. The course is declared personal; if a client becomes its owner, it moves to that client's folder.
- **Discarded alternatives:** a single repo with all four (mixes identities and owners); putting the course in a
  client's folder (contradicts what was asked today).
