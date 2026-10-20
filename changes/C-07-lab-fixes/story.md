## C-07: Fix what the blog lab found, and make Execution granularity a deterministic check

**Origin:** the blog lab (`memory/research.md#lab-blog`, `#lab-blog-5x`, `#lab-blog-controls`), 2026-10-08/09; Saúl Pérez (author): "después atendamos lo de execution y las otras fallas" → "procede".

**Triage:** change — hooks (gates), scripts, templates, agents, docs; several chained artifacts (2026-10-09)

### Story

As the author of this harness,
I want the defects the lab measured fixed in the template and the red→green granularity verified by git instead of remembered,
so that the next projects do not pay for false positives, holes in the barrier or files that do not belong to them.

### Acceptance criteria

**AC1 — `guard-git-add` parses the command, not the prose**
Given a dirty tree at session start,
When the agent runs `git commit -m "feat(add-authors-and-posts): …"`, a heredoc that merely mentions a broad add, or a broad add aimed at another repo with `-C`,
Then the hook lets them pass; a broad `git add` (`-A`, `--all`, `.`), `git commit --all` and `git commit -am "x"` are still blocked.

**AC2 — Writes through the shell cannot cross the barrier unseen**
Given a Bash command issued inside a `tester` or `implementer` role (`agent_type` or `HARNESS_ROLE`),
When it redirects, `tee`s, `sed -i`s, copies or moves into a `code` or `tests` path,
Then `guard-commands` blocks (supervised) or warns (autonomous) with "must be written with Edit/Write"; without a role nothing changes. The agent definitions say the same rule.

**AC3 — One red commit per `test→impl` group**
Given the active change's `tasks.md` declares N tasks tagged `test→impl`,
When `make tdd-check` runs and git has fewer than N `test:` commits since the base,
Then it fails naming both numbers; with N or more it passes; without the tag it checks nothing new.

**AC4 — The plan gate reads a configurable file**
Given `harness.json → plan_file` (default `plan.md`),
When `gate-plan` looks for `Status: APPROVED`,
Then it reads `<active>/<plan_file>`, so a project whose plan lives in `design.md` or an OpenSpec artifact needs no bridge file.

**AC5 — Foreign skills are not errors; project recipes have a home; template files stay in the template**
Given `.claude/skills/` has real folders that are not harness skills (e.g. OpenSpec's), a project adds `project.mk`, and `make new` runs,
When `make skills-check`, `make <project target>` and `ls` run in the project,
Then skills-check lists the foreign folders as information and errors only on a real folder shadowing a harness skill; the Makefile `-include project.mk`; the project has no `VERSION` nor the template's `CHANGELOG.md`.

**AC6 — Green and synced**
Given the three repos, When doctor and skills-check run, Then green; the content projects receive the changes.
