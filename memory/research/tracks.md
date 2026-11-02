## Two lanes (MVP and Quality): how BMAD sizes work and suggests a stack, «Choose Boring Technology», and what AI design tools accept <a id="tracks"></a>
- **Question (Saúl Pérez, 2026-11-02, C-21):** an MVP lane (mock, PRD with stories, criteria and NFRs, boring tech, tests deferred
  until the MVP is approved) and a Quality lane (the same PRD, full EPE, dev → staging → main) for any stack; «prioriza sugerir
  tecnologías aburridas, similar a BMAD».
- **Read 2026-11-02** on primary sources (repo files through `gh api`, official docs). Everything below is **[VERIFIED]** on that
  date unless marked **[OPINION]**.

### BMAD Method
- **Versions.** README on `main` (https://github.com/bmad-code-org/BMAD-METHOD): «The stable release is **v6.12** … frozen aside
  from bug fixes. **V7** is in preview alpha on this branch»; latest tag v6.12.4 (2026-10-14). The docs site
  (https://docs.bmad-method.org/) shows no version number; [OPINION] it documents v7 / late v6.12.
- **Sizing, not quality bars.** Today four planning paths: Trivial · One-session · Epic-sized · Project-sized
  (https://docs.bmad-method.org/plan/choose-a-planning-path/): «Work that fits one Build session goes straight to `bmad-build`».
  The v6.0 «levels 0-4» (`docs/explanation/faq/levels-and-tracks-faq.md` at v6.0.0-alpha.23) and «Quick Flow» («from idea to working
  code in two commands - no Product Brief, no PRD, no Architecture doc», whose use cases include «Prototyping and spikes»,
  `docs/explanation/quick-flow.md` at v6.0.4) are gone from the current docs. **There is no separate prototype lane**: BMAD sizes how
  much planning a change gets, not how much testing. [OPINION] C-21's MVP lane is new relative to BMAD: it keeps the planning
  (PRD with criteria) and defers the tests, which is the opposite trade.
- **Stack suggestion.** Architect persona, `skills/bmad-agent-architect/SKILL.md:10` (main; same at v6.12.4
  `src/bmm-skills/agents/bmad-agent-architect/SKILL.md:10`): «favoring boring technology, developer productivity, and trade-offs over
  verdicts». Principles, `skills/bmad-agent-architect/customize.toml:46-48`: «Boring technology for stability.» · «Developer
  productivity is architecture.» · «Rule of Three before abstraction.» Workflow `skills/bmad-architecture/SKILL.md`: «Verify any named
  technology's current version and fit on the web before binding it»; greenfield «recommend a well-known current starter (verify the
  going choice on the web first)»; brownfield «investigate before you decide … ratify the conventions already there»; the
  load-bearing calls «are *shown, not silently made*». Older v6.0.4 step-03-starter.md:9: «ALWAYS search the web to verify current
  versions - NEVER trust hardcoded versions».
- **Testing.** v6.0.4 `docs/reference/testing.md`: Quinn («Generate tests fast, iterate later») vs the TEA module («Plan first, then
  generate with traceability»); «Most projects should start with Quinn … If you later need test strategy, quality gates, … install
  TEA». main `docs/build/test-completed-work.md`: «Both `bmad-qa-generate-e2e-tests` and `bmad-tea-automate` generate tests from code
  that already exists»; ATDD «not the default test-generation path». README:95: TEA is an «Enterprise testing add-on».
  [OPINION] BMAD's default already writes tests after the code; the harness's quality lane keeps red before green.
- **AI frontend prompt.** v4.44.3 `bmad-core/tasks/generate-ai-frontend-prompt.md`: a prompt «for use with any AI-driven frontend
  development tool (e.g., Vercel v0, Lovable.ai, or similar)», four parts: High-Level Goal · Detailed Step-by-Step Instructions ·
  Code Examples, Data Structures & Constraints («state what _not_ to do») · Define a Strict Scope; «Mobile-First Approach», «Iterate,
  Don't Expect Perfection». Gone on main; its successor `skills/bmad-ux/SKILL.md:67`: «Design handoff — assemble captured Discovery
  into a producer-shaped prompt; user runs the external tool and saves outputs»; the default registry
  (`skills/bmad-ux/customize.toml:47-48`) lists only Google Stitch («emits DESIGN.md + per-screen HTML»).
- **What the harness takes:** boring technology as a bias with versions checked at a dated source (product-tech-brief); a
  tool-agnostic design prompt with goal, structure, constraints and strict scope (design-prompt.py), generated from the PRD
  instead of a UX spec. **What it does not take:** named personas, the planning-path sizing (the harness has `triage`), tests
  generated from existing code as the quality default.

### «Choose Boring Technology» (Dan McKinley)
- Essay, **2015-03-30**, https://mcfunley.com/choose-boring-technology: «Let's say every company gets about three innovation
  tokens.» · «When choosing technology, you have both known unknowns and unknown unknowns» · «Adding technology to your company
  comes with a cost.» · «“Boring” should not be conflated with “bad.”» · «Technology for its own sake is snake oil.»
- Talk, https://boringtechnology.club/ (no date on the page): «Happiness comes from shipping stuff.» · «If you behave that way you
  miss out on the part of the curve that we call "mastery."» · «Costs to operate a technology in perpetuity tend to outstrip the
  convenience you get by using something different.» · «how would we solve the problem at hand without adding anything new?»
  Two separate lines: do not merge «shipping» and «mastery» in one quote.
- **What the harness takes:** each candidate stack counts its innovation tokens (the non-boring choices), at most three, and the
  first question stays «what does the team already run?» (product-tech-brief already had it).

### AI design and prototyping tools: what input they accept
| Tool | Input | Output | Prompting guidance | Source |
|---|---|---|---|---|
| **Claude Artifacts** | text; a design system in CLAUDE.md or a theme file has «higher precedence than its own choices», the prompt beats both | «a single HTML page», no backend; scripts only from cdnjs, unpkg, jsDelivr `/npm/`, the Tailwind CDN, jQuery; ≤ 16 MiB | `/design` drafts a Claude Design canvas; designs export as .zip, PDF, PowerPoint or HTML | https://code.claude.com/docs/en/artifacts · https://support.claude.com/en/articles/17153992 |
| **v0 (Vercel)** | text; «Upload screenshots, mockups, or Figma designs»; ZIP; GitHub; Figma frame links (paid) | «Next.js, React, TypeScript, Tailwind CSS, and shadcn/ui» | «Start simple. Plan your project. Provide context. Specify and make v0 clarify. Iterate.» No length limit documented | https://v0.app/docs/faqs · /docs/figma · /docs/text-prompting |
| **Lovable** | text; «up to 10 files per message» (images, PDF, Office, `.fig`, code, MD, CSV, ZIP); Figma plugin/MCP | TanStack Start, default since 2026-05-13 (React + Vite before) | what / who / why / one key action; section by section with real copy; boundaries; plan empty, loading and error states; Knowledge for style | https://docs.lovable.dev/features/projects/chat.md · /prompting/prompting-one.md · /features/upgrade-to-tanstack-start.md (the stack) |
| **Bolt (bolt.new)** | text; images, PDF, TXT, CSV, MD, code (5 files Free / 20 paid, 5 MB each); Figma: «a single frame, not an entire Figma project» | «Node.js for the backend», «any JavaScript framework» | «Start with the application architecture, including your choice of tools, frameworks»; one feature at a time | https://support.bolt.new/building/upload-files.md · /integrations/figma.md (one frame) · /reference/supported-technologies.md · /best-practices/prompting-effectively |
| **Figma Make** | text; frames/components via «Add context» («try attaching only one design to a prompt at a time»); images; files; a URL; guidelines `.md` | React («the default framework for Figma Make files», `App.tsx`) | «More context isn't always better. It can confuse the LLM.» | https://help.figma.com/hc/en-us/articles/31304412302231 · /31722591905559 · /33665861260823 · /43639024392855 |
| **Google Stitch** | natural language; images, text or code as context; a design system extracted from a URL; voice | HTML per screen + DESIGN.md (an open format: YAML tokens plus prose) | official `enhance-prompt` skill: purpose + vibe, then **DESIGN SYSTEM (REQUIRED)** (platform, theme, hex colors), then a numbered page structure; «One change at a time for edits» | https://blog.google/innovation-and-ai/models-and-research/google-labs/stitch-ai-ui-design/ (2026-03-18) · https://github.com/google-labs-code/design.md · https://github.com/google-labs-code/stitch-skills |
- stitch.withgoogle.com/docs could not be fetched (a JavaScript app). Stitch's model modes and monthly caps appear only on third-party
  pages that disagree: not cited.
- **[OPINION] The common denominator** (what `scripts/design-prompt.py` emits): all six take plain text; attachments, Figma and URLs
  differ. So the prompt stands alone in text: goal (what, for whom, the key action) · platform · design system inline (tokens or
  «use your default, neutral») · screens per role with the stories and their criteria · states (empty, loading, error) · constraints
  and non-goals (mock data only, no backend, no auth) · scope and iteration («screen by screen; ask before coding»). Keep it to one or
  two pages; repeat the design-system block in follow-ups.
- **Revisit if:** BMAD v7 ships a prototype path or a lane by quality; a tool documents a hard prompt limit.
