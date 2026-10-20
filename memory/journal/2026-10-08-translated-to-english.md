# 2026-10-08 — Translated to English

**Who:** Saúl Pérez (author) with Claude.

## Intent
Saúl decided that the harness is written in English, identifiers included (D9 in `decisions.md`): it is a
brand-authority piece for a global audience and the ecosystem it competes in is in English. The two content projects
keep their Spanish prose on top of the English structure.

## What was done
- Full translation of the repo in one pass, with a glossary fixing terminology and the rename map (paths, skills,
  agents, hooks, scripts, Makefile targets, `harness.json` keys, profile variables, markers).
- Identifiers renamed per the map: `memory/`, `changes/`, `story.md`, `epe-0-new` … `epe-6-archive`, `epe-memory`,
  `session-retro`, `produce-content`, `cold-reader`, `dod-checker`, `PROFILE=supervised|autonomous`,
  `Status: APPROVED`, `NO-CLOSED:`.
- Hooks, scripts, `Makefile` and `harness.json` rewritten by the orchestrator; prose translated by parallel subagents,
  each over a disjoint set of files.
- The content projects regenerated on the English structure, keeping their Spanish prose.

## Verification
- `make doctor`: everything checks out (10 skills linked, 11 hooks registered, memory complete, profile read).
- `make skills-check`: 10 skills, 0 errors (frontmatter names match the new folders; cited `make` targets exist).
- Hook payload tests (files in the scratchpad, `HARNESS_PROFILE` override): guard-commands blocks `git push origin main`
  and `git reset --hard` in supervised, warns on `gh pr merge` in autonomous, lets `git push -u origin feat/main-menu`
  and a heredoc mentioning a push through; gate-plan blocks `src/app.py` without `.epe/active` in supervised, warns in
  autonomous, and passes with `Status: APPROVED`; guard-review-brief blocks a finder prompt without `memory/closed.md`
  (exit 2); skill-nudge suggests `epe-1-explore` on "user story with acceptance criteria"; profile, inbox and
  session-guard inject English context; guard-git-add stays silent without a dirty snapshot.
- `make epe-new SLUG=C-00-smoke` + `make epe-status`: creates `changes/C-00-smoke/story.md` from the development
  template and reports the pending files.
- `grep` for leftover Spanish identifiers (memoria/, cambios/, Estado:, PERFIL, old skill/hook/script names): zero hits
  outside the research evaluation of the two source harnesses, which keeps their real names.
- The two content projects were regenerated with `make new` on the English structure; their decisions, inbox and journal
  were rewritten in Spanish prose under the English headings the hooks read; `make doctor` passes in both.

## Declared debt
- No cold-reader pass over the translated skills yet.
- The two source harnesses (the course harness and the Odoo harness) remain in Spanish and are cited as such in `research.md`.
