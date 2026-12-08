# harness

**An agentic base for software and content projects: memory in the repo, a human gate before code, and hooks that
enforce it.**

Works in Claude Code, Cursor, VS Code (Copilot) and Antigravity from a single source of rules (`AGENTS.md`). Changes
run on the harness's own EPE engine or on top of [OpenSpec](https://github.com/Fission-AI/OpenSpec). Python 3 and
`make`, no other dependencies.

## See it in action

```bash
/triage                            # which rung does this request need? nothing · change · brief · PRD · codebase-context
make epe-new SLUG=C-01-my-change   # opens the change folder and activates it
/epe-1-explore                     # what already exists? what do the sources say? what doesn't fit?
/epe-2-plan                        # one test per criterion; you approve by writing "plan approved"
/epe-3-execute                     # tester writes failing tests, implementer makes them pass, evidence, PR
/epe-4-review                      # another session reviews adversarially; /epe-5-apply then /epe-6-archive
make board                         # kanban rendered from changes/, terminal and self-contained HTML
```

Until the plan is approved, `gate-plan` blocks every write to the paths listed in `harness.json → code`. The tester and
the implementer are separated by a hook (`guard-tests`) and a git check (`make tdd-check`), not by a reminder.

## Why use it

- **Memory lives in the repo.** Decisions, journal, inbox and review verdicts are one file per entry, so three machines
  and several agents merge without conflicts ([docs/memory.md](docs/memory.md)).
- **A human gate, enforced.** Story with criteria, explore, approved plan, execute, adversarial review. Profiles
  (`supervised`, `autonomous`) decide what blocks and what warns.
- **Product first when there is a product.** `/product-discovery` extracts catalogs, states, processes and roles, and
  closes with a navigable mock the stakeholder validates by clicking. The `mvp` lane builds fast from that mock and
  defers the test gates out loud until a person approves ([docs/tracks.md](docs/tracks.md)).
- **One layer, many projects.** Projects receive the harness as a vendored dependency with a manifest and a version,
  and `make harness-update` brings improvements without overwriting what you changed.
- **Born from production.** It is the generic intersection of two harnesses in real use, one for a course's content
  and one for an Odoo development environment. The evaluation is in [`memory/research/`](memory/research/) and the why
  of each choice in [`memory/decisions/`](memory/decisions/).

## Quick start

Paste one of these two prompts into your agent.

**New project (greenfield).** Clone this repo next to where the project will live, open the agent in the clone and paste:

```text
I just cloned the harness and I want to start a NEW project with it.
1. Run `make doctor`, then `make profile` and ask me my name, role and profile (supervised/autonomous).
2. Ask me: project name, flavor (development or content), author, email, owner, and where to create it. Then run
   `make new DEST=<path> FLAVOR=<flavor> NAME=<name> AUTHOR=<author> EMAIL=<email> OWNER=<owner>` and move there.
3. Run /product-brief and interview me in one round. Tell me whether a PRD is worth it (only if several people must
   agree or several epics must not diverge); if so, run /product-prd.
4. Run /product-tech-brief: ask me FIRST whether there is a team and what stack it already uses. Record the decisions
   as ADRs and the NFR budget.
5. Stop before writing any code: show me the brief, the technical brief, the first story you propose, and
   `make doctor` green. Do not commit or push anything.
```

**Existing project (brownfield, monorepo or multirepo).** Clone this repo anywhere, open the agent in **your** project
and paste:

```text
This folder is my existing project (tell me if you detect a monorepo: several apps/packages with their own manifests).
The harness is cloned at <path-to-harness>. Adopt it here WITHOUT touching my code:
1. From the harness folder run `make adopt DEST=<this repo>`. It adds the agentic layer, seeds memory/, puts its docs in
   docs/harness/ and appends a marked block to my AGENTS.md / CLAUDE.md / Makefile if they exist. Show me the diff.
2. Run `make profile` and `make doctor`.
3. Run /codebase-context: verify my conventions, pitfalls, frozen paths and tool versions against the code (not against
   stale docs), propose the <!-- harness:context --> block for AGENTS.md, and fill harness.json → code (in a monorepo,
   list the packages or apps) and blocked_commands (deploys, migrations, drops).
4. If this is one repo of several (multirepo), ask me which repo owns the product layer and point product/README.md to it.
5. Open ONE bounded first change with `make epe-new SLUG=…` and stop. Do not document the whole system, do not commit,
   do not push.
```

## Two ways to use it
**1. Generate a project** (`make new`, memory clean, own identity) or **adopt it into an existing one** (`make adopt`,
nothing replaced; see [docs/brownfield.md](docs/brownfield.md)):
```bash
make new DEST=../my-project FLAVOR=development NAME="My project" AUTHOR="Your name" EMAIL=you@mail OWNER="Your org"
make adopt DEST=../existing-repo
```
`FLAVOR=development` brings EPE templates for software (one test per criterion, truly green); `FLAVOR=content` brings
templates for pieces with an audience (brief, cold reader, dated sources) and the `produce-content` skill. Then edit
`harness.json` → `code` with the paths that require an approved plan (or let `/codebase-context` do it).

**Change engine.** By default changes live in `changes/<slug>/` with the harness templates. `make engine-openspec`
(or `make new … ENGINE=openspec`) puts the change layer on [OpenSpec](https://github.com/Fission-AI/OpenSpec):
proposal, delta specs, `design.md` carrying the gate, `tasks.md` with Execution per group, `openspec validate`/`status`/
`archive`; the harness keeps memory, profiles, hooks, roles, product layer, board and update. [docs/engines.md](docs/engines.md).

**2. Work on this template** (improve it): see [Contributing](#contributing).

**Keeping a project up to date.** The layer a project receives is a vendored dependency with a manifest and a version:
`make harness-status SRC=<template>` shows what a newer harness would change, `make harness-update` applies it,
overwriting only files you never touched, keeping and listing what you forked, preserving your `AGENTS.md` context
block. Details in [docs/updating.md](docs/updating.md); versions in [CHANGELOG.md](CHANGELOG.md).

## The optional product layer
Nothing above `changes/` is required. When there is a product behind the stories: `/product-brief` (one page),
`/product-prd` (only when several people must agree or several epics must not diverge), `/product-tech-brief` (team and
existing stack first, then candidates, then the measurable NFR budget every change inherits). Existing codebases:
`/codebase-context`. Details in [docs/epe-cycle.md](docs/epe-cycle.md) and [docs/brownfield.md](docs/brownfield.md).

## Docs

| Topic | Read |
|---|---|
| The EPE cycle step by step | [docs/epe-cycle.md](docs/epe-cycle.md) |
| Lanes: `mvp` and `quality` | [docs/tracks.md](docs/tracks.md) |
| Change engines: `epe` and OpenSpec | [docs/engines.md](docs/engines.md) |
| Adopting it in an existing codebase | [docs/brownfield.md](docs/brownfield.md) |
| Memory in the repo | [docs/memory.md](docs/memory.md) |
| Flavors: development and content | [docs/flavors.md](docs/flavors.md) |
| What each IDE reads | [docs/ides.md](docs/ides.md) |
| Keeping a project up to date | [docs/updating.md](docs/updating.md) |
| Board | [docs/board.md](docs/board.md) |
| Branch flow and releases | [docs/branch-flow.md](docs/branch-flow.md) |
| Validation by a person | [docs/validation.md](docs/validation.md) |
| Models per role | [docs/models.md](docs/models.md) |
| Rules for agents | [AGENTS.md](AGENTS.md) |
| Versions | [CHANGELOG.md](CHANGELOG.md) |

## Requirements
`git`, `python3` (≥ 3.8, no dependencies), `make`. Optional: `gh` (PRs), Claude Code or another IDE with support for
`AGENTS.md` and skills.

## Contributing

Contributions are welcome: issues, fixes, new IDE adapters, flavors, and lessons harvested from projects that run the
harness. The harness changes itself with its own cycle, so a contribution looks like any change made with it:

1. Fork, then `make doctor` and `make profile`.
2. One change per branch, `improve/<slug>` (or `fix/` or `docs/`), opened with `make epe-new SLUG=C-nn-slug` unless it
   is a typo or a docs-only fix.
3. A plan with one test per criterion, then the change. A change that alters behaviour ships a reproducible
   `changes/<slug>/check.sh`; `make checks` runs them all.
4. A changelog fragment in `changelog.d/` (`changelog.d/README.md`). Do not render `CHANGELOG.md` in your PR.
5. Open a PR against `main`. Merges are always done by a person.

Running a project generated from the harness? `make harness-harvest SRC=<project>` lists what that project learned
that could come back here (read only). Details in [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE). Projects generated from the harness keep their own license: MIT asks only that this notice travels with substantial copies of the harness files.
