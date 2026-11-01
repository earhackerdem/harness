## Agent-run validation and edge cases from the criterion (verified 2026-11-01)
Re-verified by a research subagent against the primary sources on 2026-11-01, for C-18 (`changes/C-18-agent-run-validation/`).
Four claims of the first pass were corrected (marked ✎).

### Playwright, where it runs
- **Fact:** Playwright (Node) needs Node.js 22.x, 24.x or 26.x and runs on Windows 11+, Windows Server 2019+ or WSL, macOS 14
  (Sonoma) or later, and Debian 12/13 or Ubuntu 22.04/24.04/26.04 ✎ (x86-64 or arm64). Tests run headless by default.
- **Source:** https://playwright.dev/docs/intro · consulted 2026-11-01
- **Confidence:** [VERIFIED]
- **Re-check if:** a Playwright release changes the platform table; a project uses another WSL distro (outside the list).
- **Fact:** `npx playwright install --with-deps` installs browsers plus OS dependencies; `--only-shell` installs only the
  headless Chromium shell.
- **Source:** https://playwright.dev/docs/browsers · consulted 2026-11-01 · **Confidence:** [VERIFIED]
- **Fact:** Playwright for Python is a pip package (`pip install pytest-playwright`, then `playwright install`). The two
  sources disagree on the Python version ✎: playwright.dev's Python intro says «Python 3.8 or higher», while PyPI's metadata for
  the current releases (playwright 1.64.1, pytest-playwright 0.10.0, release of 2026-10-22) says `requires_python >=3.10`. pip
  obeys PyPI, so a project on 3.8/3.9 gets an older release or none.
- **Source:** https://playwright.dev/python/docs/intro · https://pypi.org/pypi/playwright/json ·
  https://pypi.org/pypi/pytest-playwright/json · consulted 2026-11-01 (the PyPI part found by C-18's review)
- **Confidence:** [VERIFIED]. Neither page says whether Node.js must be installed separately. Headed runs on WSL need WSLg or
  `xvfb-run`: community sources only, NOT VERIFIED.

### Why the cases come from the criterion, before the code
- **Fact:** «generating tests after faulty code significantly reduces fault detection effectiveness»: 14 % of the faults
  detected against 25 % for tests generated independently of the code. Konstantinou, Tambon, Papadakis, «On the risk of coding
  before testing: An empirical study on LLM-based test generation workflow», 2026-07-06.
- **Source:** https://arxiv.org/abs/2607.05139 · consulted 2026-11-01 · **Confidence:** [VERIFIED] (abstract)
- **Fact:** traditional test-generation tools «often produce oracles that mirror the program's actual behavior rather than the
  expected one»; the paper asks whether LLM oracles do better ✎ (the sentence is about traditional tools, not LLMs). Konstantinou,
  Degiovanni, Papadakis, «Can we find bugs using LLM-generated oracles?», v1 2024-10-28.
- **Source:** https://arxiv.org/abs/2410.21136 · consulted 2026-11-01 · **Confidence:** [VERIFIED]
- **Fact:** MuTAP (mutants in the prompt) «able to detect up to 28% more faulty human-written code snippets», 2023-08-31.
- **Source:** https://arxiv.org/abs/2308.16557 · consulted 2026-11-01 · **Confidence:** [VERIFIED]
- **Fact:** Meta's ACH: 9,095 mutants, 571 privacy-hardening tests, engineers accepted 73 %; «a large proportion (49%)» of the
  tests do not also add line coverage (full text, § 6), so a coverage filter would have discarded them. 2025-01-22.
- **Source:** https://arxiv.org/abs/2501.12862 · consulted 2026-11-01 · **Confidence:** [VERIFIED]
- **Gap:** no study found measures the happy-path bias directly, nor that a heuristics list in the prompt raises detection.

### Techniques behind the six categories
- **Fact:** ISTQB CTFL v4.0.1 (2024-09-15): black-box techniques equivalence partitioning, boundary value analysis («2-value and
  3-value BVA»), decision tables, state transition (§ 4.2.1-4.2.4); experience-based error guessing, exploratory, checklist
  (§ 4.4.1-4.4.3).
- **Source:** https://www.istqb.org/wp-content/uploads/2024/11/ISTQB_CTFL_Syllabus_v4.0.1.pdf · consulted 2026-11-01
- **Confidence:** [VERIFIED]
- **Fact:** «Test Heuristics Cheat Sheet», Simon Tomes, Ministry of Testing, 2022-03-31, with ideas from Elisabeth Hendrickson,
  James Lyndsay and Dale Emery ✎: data type attacks, Interruptions, Count «0, 1, Many», Goldilocks, CRUD, «Hack the URL».
- **Source:** https://www.ministryoftesting.com/articles/test-heuristics-cheat-sheet · consulted 2026-11-01
- **Confidence:** [VERIFIED]
- **Fact:** ZOMBIES (James Grenning, 2016-10-31): Zero, One, Many (or More complex), Boundary behaviors, Interface definition,
  Exercise Exceptional behavior, Simple scenarios.
- **Source:** https://blog.wingman-sw.com/tdd-guided-by-zombies · consulted 2026-11-01 · **Confidence:** [VERIFIED]
- **Fact:** Bach's Heuristic Test Strategy Model v6.3 (the PDF is dated 2024-11-05; the download page lists 2 December 2024)
  has seven product factors, SFDIPOT ✎: Structure, Function,
  Data, Interfaces, Platform, Operations, Time (SFDPOT is the older six-element form).
- **Source:** https://www.satisfice.com/download/heuristic-test-strategy-model · consulted 2026-11-01 · **Confidence:** [VERIFIED]
- **Fact:** Principles of Chaos Engineering: build a hypothesis around steady state, vary real-world events, run in production,
  automate, minimize blast radius (page last updated March 2019). In a harness: local only, never production [OPINION].
- **Source:** https://principlesofchaos.org/ · consulted 2026-11-01 · **Confidence:** [VERIFIED]

### The method's first real run: odoo-harness PR #37 (measured 2026-11-01)
- **Fact:** on a read-only board of a git panel, run by another session with the C-18 method: setup 2 min
  (`just ramas-ui-headless 8893`, URL answered 200 in 1 ms); `validation.md` part 11 of 11 ✅, each with its screenshot looked
  at (17 distinct screenshots across both parts); 39 break cases from `story.md`; final run **51 ok · 0 NO · 7 obs** after 4
  runs (part A 11-13 s, part B 70 s per run; script and fixture written in ~12 min). **4 real defects**, each red → green: «hace 1 días» (low), the 256 KB + 1
  boundary said «pesa 256 KB (más de 256 KB)» (low), a long word overflowed its card and covered the other columns (medium), a
  git timeout showed the raw `TimeoutExpired` repr with the repo path and arguments (low). The overflow and the timeout were
  seen in the screenshots, not in the DOM. What paid most: looking at screenshots, three-value boundaries, a broken `git` first
  in the PATH. 7 observations had no expected in the criteria and were escalated (a branch deleted while viewed, the tab after
  Refresh, a commit dated in the future, a duplicated story id…).
- **Fact (NOT VERIFIED on the files: from the orchestrator's summary to C-18 only, as is «~30 min in all»):** what its
  `validation.md` lacked to be run as written: (1) which example repo/fixture to use for cases that cannot
  run on real data («edit without committing», «a commit arrives»); (2) what each named datum is exactly («el repo grande»);
  (3) how to mask screenshots of real data; (4) each expected as a verifiable datum (hash, number, exact text), not prose. The
  first NOs were the script's, not the system's: a fake `git` without `+x`, a substitution that lost the capitals, an init
  script repeated on reload, git stripping `<>` from an author name, a comment that disabled a masking line. The Docker suites
  were not run by that session (build cap) and were closed by the orchestrator.
- **Source:** odoo-harness `origin/feat/panel-tablero-por-commit` (19f224d, 2026-11-01),
  `changes/_archive/panel-tablero-por-commit/pase/agente-resultado.md` and `evidence.md` § «Validación ejecutada por el agente»;
  the orchestrator's summary to C-18 · consulted 2026-11-01
- **Confidence:** [VERIFIED] on the files for the numbers, defects, timings and the script's own failures; the list of four
  gaps NOT VERIFIED (above). The repository is private (DIC Consultores), so readers outside it cannot re-check. One run, one
  project, one session: a first measurement, not a rate.
- **Re-check if:** a second project runs the method; the numbers of a run with `Fixture:`/`Masking:` from the start.

### Tools that force errors (a project's option)
- **Fact:** Hypothesis, property-based testing for Python, shrinks a failure to a minimal case; fast-check does the same for
  JS/TS; StrykerJS mutation testing has an incremental mode (`--incremental`); mutmut (Python) runs on Windows only inside WSL.
- **Source:** https://hypothesis.readthedocs.io/en/latest/ · https://fast-check.dev/docs/introduction/ ·
  https://stryker-mutator.io/docs/stryker-js/incremental/ · https://mutmut.readthedocs.io/en/latest/ · consulted 2026-11-01
- **Confidence:** [VERIFIED]
