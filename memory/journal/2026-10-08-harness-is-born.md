# 2026-10-08 — The mother template is born from two production harnesses

**Who:** Saúl Pérez (author) with Claude.

## Intent
Saúl asked to review the two harnesses he had configured, one in an employer's repo (content for a course) and one in
a client's repo (an Odoo development environment), evaluate both, and generate here a harness he could use as the
starting point for any programming and/or content-generation project. Three destinations: content for the personal
brand (earhackerdem), a process course for devs, and a publishable development harness under an employer's brand
(retired the same day, D8).
Then: «decide dónde guardarlos según mi petición» (decide where to store them per my request), «no subas a ningún repo
público hasta que autorice» (do not push to any public repo until I authorize it), «prefiero Makefile salvo razones
reales para just» (I prefer Makefile unless there are real reasons for just).

## What was done
- Full read of both harnesses; evaluation in `memory/research.md#evaluation`.
- Base in `~/projects/personal/harness/`: `harness.json` (per-project configuration), 12 generic hooks in Python 3.9
  with `_config.py`/`_harness.py`/`_profile.py`, 10 skills (EPE 0-6, epe-memory, session-retro, produce-content),
  templates per flavor (development / content / common), `cold-reader` and `dod-checker` agents, bridges for
  Cursor, VS Code and Antigravity, `Makefile`, scripts (doctor, profile, epe-new, new-project, inbox,
  worktrees, check-prs, check-memory, skills-check, skills-link, retro), docs and memory.
- Decisions D1-D7 in `decisions.md` (locations, synthesis, configuration, profiles, make, exclusions, upstream).
- The three projects generated with `make new` (see their journals). No push and no remote repos: Saúl asked for that.

## Verification
- `python3 -m py_compile` over hooks and scripts; `bash -n` over the `.sh` files; settings and harness JSON valid.
- Hooks tested with payloads (`make hook-test`): gate-plan blocks in supervised and warns in autonomous; guard-commands
  blocks `git push origin main` and `gh pr merge` and lets `git push origin feat/x` through; guard-git-add lets through
  with no dirty snapshot. Details in the session close.
- `make doctor` on the base and on the three generated projects.

## Declared debt
- Hooks not tested inside Cursor or VS Code (inherited from the Odoo harness).
- The branded development copy is not a remote repo yet: Saúl decides when and under what name it gets published.
- No `skill-creator` evaluation of the new skills; the source ones had it.
- The `content/STYLE.md` template does not exist yet: the first change of each content project writes it.
