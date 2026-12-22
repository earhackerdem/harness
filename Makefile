# Harness: day-to-day recipes. `make` alone lists them.
SHELL := /bin/bash
.DEFAULT_GOAL := help
.PHONY: help doctor profile skills-link skills-check new adopt engine-openspec harness-status provenance harness-update harness-harvest antigravity antigravity-permisos mutation install-hooks hook-test epe-new epe-status tdd-check validation-check board board-serve product-init inbox closed changelog decision-next memory-migrate memory-check memory-swept retro check-prs worktrees worktrees-clean

help: ## List the recipes
	@grep -hE '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2}'

## --- setup ---
doctor: ## Does everything check out? tools, harness.json, linked skills, hooks, memory, profile
	@bash scripts/doctor.sh

profile: ## Your local profile (NAME, ROLE, PROFILE=supervised|autonomous) for the agent's hooks
	@bash scripts/profile.sh

.PHONY: model-profile
model-profile: ## Optional, per machine: MODELS=economy (sonnet + opus advisor + effort medium) | MODELS=default; bare shows it and the effort in effect (docs/models.md)
	@FORCE=$(FORCE) python3 scripts/model-profile.py $(or $(MODELS),show)

skills-link: ## Regenerate the symlinks .claude/skills/<n> -> .agents/skills/<n> (Claude Code only reads .claude/skills/)
	@bash scripts/skills-link.sh

skills-check: ## Check the harness's own skills: frontmatter, links, cited targets, symlinks. SKILLS="a b" to narrow
	@python3 scripts/skills-check.py $(SKILLS)

new: ## New project from this template: make new DEST=../my-project FLAVOR=development|content NAME=… AUTHOR=… EMAIL=… OWNER=… [ENGINE=openspec]
	@bash scripts/new-project.sh "$(DEST)" "$(FLAVOR)" "$(NAME)" "$(AUTHOR)" "$(EMAIL)" "$(OWNER)" "$(ENGINE)"

adopt: ## Bring the harness INTO an existing repo without touching its code: make adopt DEST=../existing-repo [FLAVOR=…] [NAME=…] [AUTHOR=…] [EMAIL=…] [OWNER=…]
	@bash scripts/adopt.sh "$(DEST)" "$(or $(FLAVOR),development)" "$(NAME)" "$(AUTHOR)" "$(EMAIL)" "$(OWNER)"

engine-openspec: ## Switch the change layer to OpenSpec (pinned; forks its schema with the harness rules): make engine-openspec [TOOLS=claude,cursor,github-copilot]
	@bash scripts/openspec-engine.sh "$(or $(TOOLS),claude,cursor,github-copilot)"

harness-status: ## What `make harness-update` would do, writes nothing: make harness-status SRC=../harness
	@python3 "$(SRC)/scripts/harness-sync.py" status --root . --src "$(SRC)"

harness-update: ## Bring a newer harness in: overwrites untouched owned files, keeps and lists forks, removes retired files. make harness-update SRC=../harness [FORCE=1]
	@python3 "$(SRC)/scripts/harness-sync.py" update --root . --src "$(SRC)" $(if $(FORCE),--force,)

antigravity: ## Write what Antigravity reads (.agents/hooks.json, .agents/agents/) from .claude/: make antigravity [CHECK=1]
	@python3 scripts/antigravity-sync.py $(if $(CHECK),--check,)

antigravity-permisos: ## Translate .claude/settings.json permissions.allow into Antigravity's allow rules (outside the repo: dry run; APPLY=1 writes, TARGET=ide|cli|both)
	@python3 scripts/antigravity-permisos.py --target $(or $(TARGET),ide) $(if $(APPLY),--apply,)

mutation: ## Mutation testing of ONE python file: where do the tests only confirm? make mutation FILE=x.py CMD="python3 {root}/t.py" [SINCE=REF] [SKIP=str] [JOBS=4]
	@python3 scripts/mutation.py --root . --file "$(FILE)" --cmd "$(CMD)" $(if $(SINCE),--since $(SINCE),) $(if $(SKIP),--skip $(SKIP),) $(if $(JOBS),--jobs $(JOBS),)

harness-harvest: ## Lessons from a project back into the template (read-only diff of meta-improvements): make harness-harvest SRC=../my-project
	@python3 scripts/harness-harvest.py "$(SRC)"

install-hooks: ## Install the local git hooks: commit-msg (provenance trailers) always; the prek pre-push gate only if the project has a prek config
	@bash scripts/install-hooks.sh

hook-test: ## Run a hook with a payload FROM A FILE: make hook-test HOOK=gate-plan PAYLOAD_FILE=/tmp/p.json [PROFILE=autonomous]
	@HARNESS_PROFILE=$(or $(PROFILE),supervised) python3 .claude/hooks/$(HOOK).py < "$(PAYLOAD_FILE)"; echo "(exit $$?)"

## --- EPE cycle ---
epe-new: ## Open a change: make epe-new SLUG=C-01-slug [STORY=path.md]
	@bash scripts/epe-new.sh "$(SLUG)" $(STORY)

epe-status: ## Show the active EPE change and the state of its plan
	@if [ ! -f .epe/active ]; then echo "No active change (make epe-new SLUG=<slug>)"; exit 0; fi; \
	d=$$(cat .epe/active); echo "Active change: $$d"; \
	for f in story exploration plan tasks evidence validation; do \
	  [ -f "$$d/$$f.md" ] && echo "  ✅ $$f.md" || echo "  ·  $$f.md (pending)"; done; \
	[ -f "$$d/plan.md" ] && grep -m1 -E '^Status:' "$$d/plan.md" || true

tdd-check: ## Red before green: the newest `test:` commit exists and harness.json → tests is untouched since. make tdd-check [SINCE=ref]
	@python3 scripts/tdd-check.py $(if $(SINCE),--since $(SINCE),)

validation-check: ## Is validation.md ready for the human? setup, cases per criterion to break it, the agent's result for each. make validation-check [CHANGE=folder] [STAGE=cases]
	@python3 scripts/validation-check.py $(if $(STAGE),--stage $(STAGE),) $(CHANGE)

.PHONY: checks
# ONLY reaches the script through the environment ("$$ONLY"), never pasted into the shell line (C-20's lesson) (C-22)
checks: ## Every change's check.sh with the argument its Usage: line declares (<hooks-dir> or the root), and one total. make checks [LIST=1] [ONLY=C-17]
	@python3 scripts/checks.py $(if $(LIST),--list,) $(if $(ONLY),--only "$$ONLY",)

board: ## The board rendered from the change folders: markdown here + .harness/board.html (no state, no network)
	@python3 scripts/board.py

board-serve: ## Serve the board on 127.0.0.1 (PORT=8765) so card links open the files
	@python3 scripts/board.py --format html --serve $(or $(PORT),8765)

product-init: ## Create the optional product/ folder (brief → PRD → technical brief) with its README
	@mkdir -p product && [ -f product/README.md ] || cp .agents/skills/product-brief/product-README.md product/README.md; echo "product/ ready: /product-brief → /product-prd (if needed) → /product-tech-brief"

.PHONY: track track-check design-prompt mock-feedback mock-aprobar
# TO, APPROVED_BY and NO_FLOW reach the script through the environment ("$$VAR"), never pasted into the shell line (C-20's
# lesson), and count only when given on make's command line: «MVP approved» is a person's gate, a name exported by the shell is
# nobody's approval of this MVP, and an exported TO must not turn `make track` into a switch. A «$» in them is make syntax:
# write «$$». A MAKEFLAGS exported by the shell also reads as the command line (memory/closed/, C-21 review) (C-21)
track: ## The project's lane (harness.json → track: mvp | quality) and what it relaxes. Switch: make track TO=mvp | TO=quality APPROVED_BY="<name>" [NO_FLOW="<reason>"]
	@to="$(if $(filter command line,$(origin TO)),$$TO)"; if [ -z "$$to" ]; then python3 scripts/track.py status; else python3 scripts/track.py set --to "$$to" --approved-by "$(if $(filter command line,$(origin APPROVED_BY)),$$APPROVED_BY)" --no-flow "$(if $(filter command line,$(origin NO_FLOW)),$$NO_FLOW)"; fi

track-check: ## Is the project ready for its lane? mvp: PRD with criteria and NFRs, an approved mock, fresh design prompt · quality: + NFR budget, tests, branch_flow
	@python3 scripts/track.py check

design-prompt: ## The mock's prompt for Claude Artifacts, v0, Lovable, Bolt, Figma Make or Stitch, from the PRD → product/design-prompt.md [PRD=…]
	@python3 scripts/design-prompt.py $(if $(PRD),--prd "$$PRD",)

mock-feedback: ## Review layer on a mock (feedback per section, capture order, data origin): make mock-feedback FILE=product/prototipos/x.html [VERSION=n] [CAMBIOS="…"]
	@test -n "$(FILE)" || { echo "usage: make mock-feedback FILE=product/prototipos/<slug>.html [VERSION=n] [CAMBIOS=\"…\"]"; exit 2; }
	@python3 scripts/mock-feedback.py "$(FILE)" $(if $(VERSION),--version "$(VERSION)") $(if $(CAMBIOS),--cambios "$$CAMBIOS")

# APROBADO_POR counts only on make's command line: a value exported in the environment is nobody's approval.
mock-aprobar: ## Record a person's approval of a mock (they paste it in the chat): make mock-aprobar FILE=… APROBADO_POR="<name>"
	@test -n "$(FILE)" || { echo "usage: make mock-aprobar FILE=product/prototipos/<slug>.html APROBADO_POR=\"<name>\""; exit 2; }
	@python3 scripts/mock-feedback.py --aprobar "$(FILE)" --por "$(if $(filter command line,$(origin APROBADO_POR)),$$APROBADO_POR)"

## --- memory ---
inbox: ## The whole inbox in memory/inbox/ (the hook only shows 3)
	@python3 scripts/inbox.py

# FULL and BASE count only on make's command line (C-35): a BASE exported by the shell or CI would silently change which
# verdicts are marked «new in this branch», and the index a review carries must be the one the person asked for.
closed: ## The closed-verdicts index for a review prompt: one line per verdict (date · state · title · path). FULL=1: every verdict whole. BASE=<ref> (default origin/main, then main): this branch's own entries are marked not binding
	@python3 -c 'import sys; sys.path.insert(0, ".claude/hooks"); import _memory; print(_memory.render_closed(".", full=sys.argv[1] not in ("", "0"), base=sys.argv[2] or None), end="")' "$(if $(filter command line,$(origin FULL)),$$FULL)" "$(if $(filter command line,$(origin BASE)),$$BASE)"

changelog: ## Render CHANGELOG.md from changelog.d/ (newest first, then _legacy.md). On main or in a release PR, never in a change PR
	@python3 -c 'import sys; sys.path.insert(0, ".claude/hooks"); import _memory; open("CHANGELOG.md", "w", encoding="utf-8").write(_memory.render_changelog("."))' && echo "CHANGELOG.md rendered from changelog.d/"

decision-next: ## The next free decision id (D<n>) for memory/decisions/D<n>-slug.md
	@python3 -c 'import sys; sys.path.insert(0, ".claude/hooks"); import _memory; print("D%d" % (max([n for n, _ in _memory.decision_ids(".")] or [0]) + 1))'

memory-migrate: ## Old single memory files (inbox.md, closed.md…) → one file per entry, lossless by check. DRY_RUN=1 writes nothing
	@python3 scripts/memory-migrate.py --root . $(if $(DRY_RUN),--dry-run,)

memory-check: ## Mechanical leads: repo memory (duplicate ids, unknown statuses, old files) and stale private memories
	@python3 scripts/check-memory.py

memory-swept: ## Record that memory was swept (resets the unswept-compactions notice)
	@python3 .claude/hooks/memory-compaction.py swept </dev/null

retro: ## Mechanical retro of a session: make retro ID=<session-id>
	@python3 scripts/retro-transcript.py --find $(ID)

## --- git ---
provenance: ## Provenance of the commits of this branch (harness, profile, flow, agent, model, effort): make provenance [RANGE=origin/main..HEAD]
	@python3 scripts/commit-trailers.py summary $(RANGE)

check-prs: ## Open PRs: broken stacks, branches behind, files touched by more than one PR (needs gh)
	@python3 scripts/check-prs.py

worktrees: ## Worktree inventory: live vs zombie (deletes nothing)
	@python3 scripts/worktrees.py

worktrees-clean: ## Remove clean zombie worktrees
	@python3 scripts/worktrees.py --clean

.PHONY: orchestrate
orchestrate: ## Headless children (/epe-orchestrator): make orchestrate CMD="deny | worktree … | launch … | wait | progress <name> | stop <name>"
	@bash scripts/orchestrate.sh $(CMD)

.PHONY: flow promote hotfix backmerge tag
# TO, ACCEPTED_BY, VERSION and SLUG reach the script through the environment ("$$VAR"), never pasted into the shell line:
# a name with a backtick or a quote is data. ACCEPTED_BY and VERSION count only when given on make's command line, not
# exported by the shell (an acceptance nobody gave for this promotion). A «$» in them is make syntax: write «$$» (C-20 review)
flow: ## dev → staging → main (harness.json → branch_flow): what waits at each stage, and drift. docs/branch-flow.md
	@python3 scripts/branch-flow.py status

promote: ## Promotion PR with its gate: make promote TO=staging (suites + validation) | TO=main ACCEPTED_BY="<name>" [VERSION=…] [DRY_RUN=1]
	@python3 scripts/branch-flow.py promote --to "$$TO" --accepted-by "$(if $(filter command line,$(origin ACCEPTED_BY)),$$ACCEPTED_BY)" --version "$(if $(filter command line,$(origin VERSION)),$$VERSION)" $(if $(DRY_RUN),--dry-run,)

hotfix: ## Start a hotfix from main: make hotfix SLUG=fix-x (branch hotfix/<slug>, PR to main, then make backmerge)
	@python3 scripts/branch-flow.py hotfix "$$SLUG"

backmerge: ## After a hotfix merged into main: PRs main → staging and main → dev for what they lack [DRY_RUN=1]
	@python3 scripts/branch-flow.py backmerge $(if $(DRY_RUN),--dry-run,)

tag: ## After a person merged a release: annotated vX.Y.Z on main, the new fragments as its message: make tag [VERSION=x.y.z] [DRY_RUN=1]
	@python3 scripts/branch-flow.py tag --version "$(if $(filter command line,$(origin VERSION)),$$VERSION)" $(if $(DRY_RUN),--dry-run,)

# Project-owned recipes (test, run, deploy…): put them in project.mk, which harness-update never touches.
-include project.mk
