## Evaluation of the two source harnesses <a id="evaluation"></a>
- **Source:** full read of the course harness (an employer's repo: CLAUDE.md, 10 skills, 9 hooks, memoria/, 150+
  journal entries) and the Odoo harness (a client's repo: AGENTS.md, CLAUDE.md, 9 EPE skills, 12 hooks, docs/07 and
  /09, memoria/) · 2026-10-08 · **[VERIFIED]** on the files, not on their live use.

### The course harness (an employer's, content for a course; ~3 months of use, one person)
| Strength | Evidence |
|---|---|
| Most complete memory layer: `investigacion.md`, `cerrado.md`, `meta-mejoras.md`, `radar.md`, fragmented journal with a measured why | `memoria/README.md`, `memoria/bitacora/README.md` (table of reproduced conflicts) |
| Every rule carries its measurement: «3 de 13 memorias mentían» (3 of 13 memories were lying), «15 de 40 sesiones sin skill» (15 of 40 sessions without a skill), «14 de 21 findings sobre el DoD» (14 of 21 findings about the DoD), «5% de solape entre lentes» (5% overlap between lenses) | `CLAUDE.md`, `barrer-memorias`, `revisar-adversarial` |
| Concurrency hooks (session-guard with zombies, guard-git-add with snapshot) born from a real collision | `session-guard.py`, `guard-git-add.py` |
| Adversarial review / apply pair with finders per lens, validators by reproduction, rounds calibrated by the diff, idempotent traceability in the PR | `revisar-adversarial/SKILL.md`, `aplicar-feedback/SKILL.md` |
| Measured retro (`retro-transcripcion.py`) with a declared blind spot instead of «ninguno» (none) | `evaluar-sesion`, `scripts/retro-transcripcion.py` |
| `lector-frio` and `verificador-dod` agents evaluated with cases (13 of 15 defects; 1 of 3 stumbles real) | journal 2026-10-06 |

| Weakness | Evidence |
|---|---|
| A 221-line `CLAUDE.md` with the history embedded in the normative sentence; the 43.7 KB `revisar-adversarial` loaded truncated in a long session | `CLAUDE.md`, closing note in the skill |
| Claude Code only: no `AGENTS.md`, no bridges to other IDEs | absence of `AGENTS.md`, `.cursor/`, `.github/` |
| Hooks coupled to course paths (the course's module folder); «si la carpeta cambia y la regex no, el gate se apaga en silencio» (if the folder changes and the regex does not, the gate goes silent) | `guard-skill-contenido.py` |
| Edit hooks do not see writes made through Bash; measured 10 writes, 0 warnings in bypass mode | `CLAUDE.md` § limit |
| Profile without blocking levels: everything warns, nothing blocks | `perfil.py` |
| 20+ `check-*` gates and renderers: enormous value for the course, zero portability | `Makefile`, `scripts/` |

### The Odoo harness (a client's Odoo environment; ~1 week, recent design)
| Strength | Evidence |
|---|---|
| `AGENTS.md` as single source + a 40-line `CLAUDE.md` bridge; multi-IDE with canonical `.agents/skills/` and symlinks; `_harness.py` adapts payloads from Claude, VS Code, Copilot CLI and Cursor | `AGENTS.md`, `docs/09-IDES.md`, `_harness.py` |
| Per-hook profiles (`arquitecto` blocks / `desarrollador` warns) with a deterministic `gate-plan` over `.epe/activo` + `Estado: APROBADO` | `gate-plan.py`, `guard-arquitecto.py`, D4 |
| Full EPE cycle in 7 short skills (40-80 lines) with per-phase templates and a non-technical `validacion.md` for whoever approves | `.agents/skills/epe-*`, `templates/` |
| Compact, actionable house rules («cita o calla» — cite or stay silent, «verde real» — truly green, calibrated skeptical partner) | `AGENTS.md` |
| Idempotent `cliente-init`: the client's memory lives in its own repo; the environment only drops templates | D8, `cliente-init.sh` |
| `skills-check.py` and `skill_nudge.py` (suggestion by topic, once per session) | `scripts/`, hooks |

| Weakness | Evidence |
|---|---|
| Thinner memory: no `investigacion.md` or `meta-mejoras.md` in the environment nor in the client templates | `templates/memoria-README.md` |
| Odoo coupling in hooks and skills (`sh_repos/` paths, `just compile-*` recipes, nudge map, `odoo_lint`) | `gate-plan.py`, `guard-arquitecto.py`, `skill_nudge.py` |
| Hooks in Cursor and VS Code tested with payloads from the documentation, not inside the IDE | D7 «no verificado aún» (not verified yet) |
| `just` as an extra dependency (with a forwarding Makefile) | `Makefile` shim |
| Little real use yet: the measurements are inherited from the course harness, not its own | journal entries 2026-10-01 to 10-08 |

### What they share (and why it is the core of the base)
Memory in the repo with one journal file per entry and an inbox · local profile without email · session-guard +
guard-git-add · check-bitacora on Stop · guard-review-brief + `cerrado.md` · memorias-compactacion · skeptical partner ·
always a PR, merge is human · «calibra, no ritualices» (calibrate, don't ritualize).
