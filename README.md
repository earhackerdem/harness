# harness — an agentic base for software and content projects

Saúl Pérez's (earhackerdem) harness for starting any project, software or content, with the same agentic layer:
**memory in the repo** (decisions, journal, inbox, verdicts), the **EPE cycle** with a human gate (story with
criteria → explore → approved plan → execute → adversarial review), **profiles** that block or warn, and
**deterministic hooks** that don't depend on anyone remembering. It works in Claude Code, Cursor, VS Code (Copilot)
and Antigravity with a single source of rules (`AGENTS.md`).

It was born from two harnesses in production, one for a course's content and one for an Odoo development
environment. What's here is the generic intersection of both, measured and domain-free. The evaluation of the two is
in [`memory/research.md`](memory/research.md) and the why of each choice in [`memory/decisions.md`](memory/decisions.md).
The repo is in English by decision (D9); the memory of generated projects can be in any language.

## Start here: two prompts to paste into your agent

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

**2. Work on this template** (improve it): `make doctor`, read `AGENTS.md` and `memory/`.

**Keeping a project up to date.** The layer a project receives is a vendored dependency with a manifest and a version:
`make harness-status SRC=<template>` shows what a newer harness would change, `make harness-update` applies it,
overwriting only files you never touched, keeping and listing what you forked, preserving your `AGENTS.md` context
block. Details in [docs/updating.md](docs/updating.md); versions in [CHANGELOG.md](CHANGELOG.md).

## The optional product layer
Nothing above `changes/` is required. When there is a product behind the stories: `/product-brief` (one page),
`/product-prd` (only when several people must agree or several epics must not diverge), `/product-tech-brief` (team and
existing stack first, then candidates, then the measurable NFR budget every change inherits). Existing codebases:
`/codebase-context`. Details in [docs/epe-cycle.md](docs/epe-cycle.md) and [docs/brownfield.md](docs/brownfield.md).

## The cycle, in five lines
```bash
/triage           # which rung does this request need? nothing · change · brief · PRD · codebase-context
make epe-new SLUG=C-01-my-change   # opens the change folder and activates it
# in the agent:
/epe-1-explore    # what already exists? what do the sources say? what doesn't fit?
/epe-2-plan       # plan with one test per criterion; approved by writing "plan approved"
/epe-3-execute    # code or piece + verification + evidence + validation + PR (development: tester → implementer per task)
/epe-4-review     # (another person or session) adversarial review; then /epe-5-apply, which ends with /epe-6-archive in the same PR
make board        # kanban rendered from changes/: terminal table + one self-contained HTML, no state of its own
```
In development, each task that touches code runs as the plan decided: a `tester` agent writes the failing tests from
the criteria, an `implementer` agent makes them pass without touching them. The barrier is a hook (`guard-tests`) and
a git check (`make tdd-check`), not a reminder. Detail: [docs/epe-cycle.md](docs/epe-cycle.md) · rules: [AGENTS.md](AGENTS.md) · what each IDE reads:
[docs/ides.md](docs/ides.md) · memory: [docs/memory.md](docs/memory.md) · flavors: [docs/flavors.md](docs/flavors.md) · board: [docs/board.md](docs/board.md).

## Requirements
`git`, `python3` (≥ 3.8, no dependencies), `make`. Optional: `gh` (PRs), Claude Code or another IDE with support for
`AGENTS.md` and skills.
