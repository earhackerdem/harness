## C-18: the agent runs every case of `validation.md` (setup first) and tries to break each criterion before the human sees it

**Origin:** Saúl Pérez (author), 2026-11-01, from his projects: «la validación que dejas para mí como humano es buena y es mi
responsabilidad, pero idealmente deberías hacerla el agente responsable también, para esto usar playwright, ya que funciona en
windows wsl, mac y linux, que lea los casos de la validación y los ejecute, si tiene que correr comandos como just up y just
ramas-ui que los ejecute primero, igual investiga si hay una forma de generar casos límite mínimos, normalmente solo probamos los
happy path, pero tenemos que forzar a que salgan errores y también tenemos que ser creativos de forma destructiva en términos de
esforzarnos en romper nosotros el sistema y no que le toque esto a los clientes donde cuesta tiempo, dinero, estrés y
desconfianza». What GlobalHealth brought in 0.3.1 (`epe-3-execute § Final verification`, step 2) is a free pass: no case of
`validation.md` is run one by one, there is no setup step, nothing checks each case has a result, and the edge cases are a loose
list (emoji, maximum length, double submit) with no minimum per criterion.
**Triage:** change, several chained artifacts — the validation template, a new gate (`scripts/validation-check.py` + `make`),
three skills that hand the validation over (`epe-3-execute`, `epe-5-apply`, `epe-autopilot`), the review's DoD, docs and a
research note (2026-11-01).

### Story
As the person who validates a change (Saúl, or a client's approver), I want the agent to run the setup and every case of
`validation.md` itself, with cases written from each criterion to break it, and a gate that refuses to hand me the validation
while any case lacks the agent's result, so that the errors are found by us before a client pays for them in time, money, stress
and trust.

### Acceptance criteria
**AC1 — A validation the agent can run.** Given the development template `validation.md`, When someone reads it, Then it has a
`## Setup` block (the commands to start the system, a `Ready when:` URL or output, and a `Run:` command for the agent's cases), and
per criterion the human's steps with their `[ ]` box plus a table of cases (`Case | Technique | Attempt | Expected (from the
criterion) | Agent result | Evidence`) whose agent column is separate from the human's box.
**AC2 — The gate refuses an unrun case.** Given a `validation.md` where case `AC2.3` says `pending`, another says `FAIL`, another
says `PASS` with its screenshot `validation/AC1.1.png` missing on disk, When `make validation-check CHANGE=<folder>` runs, Then it
exits 1 naming each case and why; and given every case `PASS` with its evidence on disk, `FIXED <commit>` or `ESCALATED <where>`,
it exits 0 and says the validation is ready for the human.
**AC3 — The gate refuses a criterion nobody tried to break.** Given a story with AC1-AC3 and a `validation.md` where AC3 has no
section, AC2 has only its happy case, and AC1 covers `boundary` and `invalid` but says nothing of `zero-many`, `interruption`,
`permission` or `dependency`, When the gate runs (also with `STAGE=cases`, before any result exists), Then it exits 1 naming AC3
as missing and, per criterion, each of the six categories with neither a case nor a `Not applicable: <category> — <reason>`; a
category marked not applicable without a reason also fails; a criterion whose six categories are covered or excused passes.
**AC4 — Expected comes from the criterion, not from what was observed.** Given cases committed with their `Expected` while every
result was `pending`, When a later commit changes an `Expected` cell and the gate runs, Then it exits 1 naming the case, unless the
cell says `(revised: <reason>)`; outside git, or with the file untracked, this check is skipped and the output says so.
**AC5 — Hooked where the validation is handed over.** Given `epe-3-execute`, `epe-5-apply`, `epe-autopilot` and the review's DoD,
When the agent reaches the hand-over, Then each says to run `## Setup` first, run every case (Playwright script or the browser
tool's steps saved next to the change), look at every screenshot, fix a defect red → green (`FIXED`) or escalate it, and pass
`make validation-check` before the human gets `validation.md`; `epe-3-execute` writes the cases from the story before the first
task and checks them with `STAGE=cases`.
**AC6 — Portable and written where people read it.** Given macOS (bash 3.2, python 3.8+), Linux and WSL, When the gate runs,
Then it needs only python3's standard library and reads files (Playwright stays the project's); and `docs/validation.md` and
`memory/research/edge-cases.md` say how a project fills `## Setup`, where Playwright runs (with dated sources), the six categories
with their technique and source, and when property-based or mutation testing is worth recommending (an option, not a rule).

**AC7 — What the first real run was missing** (added 2026-11-01 after odoo-harness PR #37, the method's first real run: 11/11
cases, 39 break cases, 4 real defects, and four gaps that kept its `validation.md` from being run as written). Given a
`validation.md` whose `## Setup` has no `Fixture:` line (the example repo or data the cases that cannot touch real data run on) or
no `Masking:` line (how screenshots of real data are masked before they are committed), When the gate runs, Then it exits 1 naming
the missing line; `Fixture: none — <reason>` and `Masking: none — <reason>` are valid. Given a case whose `Expected` carries no
verifiable datum (no number, no quoted or code text), When the gate runs, Then it passes with a warning naming the case. And the
template and `docs/validation.md` ask for the data glossary (what each named datum is exactly), the expected as an exact datum,
and a smoke run of the agent's own script before believing its failures; `epe-3-execute` says it too.

### Notes
**Assumptions by delegation** (Saúl Pérez, author, via `/epe-autopilot`):
- Six categories, each either a case or a reason (`boundary`, `invalid`, `zero-many`, `interruption`, `permission`,
  `dependency`), not the twelve of the research: calibrate, don't ritualize. A reason costs one line; a criterion with nothing
  to execute (pure documentation) writes `Not applicable: all — <reason>`, and the gate counts those in its summary so they are
  visible. Lost: twelve always (ritual) and "whatever the agent thinks" (that is today's loose list).
- The gate is Python (stdlib), like the other `scripts/`; the harness already needs python3 ≥ 3.8 (`scripts/doctor.sh:12`) and
  cannot need Node. Lost: a bash parser (markdown tables in bash 3.2 are fragile) and a Node runner (Playwright is the project's).
- Results are `PASS`, `FIXED <ref>`, `ESCALATED <ref>`; `pending`, empty or `FAIL` block. A path-like evidence must exist relative
  to the change folder. The gate cannot prove the agent ran the case; it proves a result and its artifact exist, and AC4 proves
  the expectation predates the result. Declared, not hidden.
- Content flavor: untouched (no running system; its adversary is the cold reader). OpenSpec engine: no `story.md`, so the
  criteria come from `validation.md` itself and the output says so.
- C-18 dogfoods it: its own `validation.md` uses the new format and passes the gate.
- Out of scope: running Playwright from the harness, a `harness.json` key for property/mutation testing (a project writes its
  recipe in `project.mk`), checking who ticked the human's box.
