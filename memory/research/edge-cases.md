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

### Tools that force errors (a project's option)
- **Fact:** Hypothesis, property-based testing for Python, shrinks a failure to a minimal case; fast-check does the same for
  JS/TS; StrykerJS mutation testing has an incremental mode (`--incremental`); mutmut (Python) runs on Windows only inside WSL.
- **Source:** https://hypothesis.readthedocs.io/en/latest/ · https://fast-check.dev/docs/introduction/ ·
  https://stryker-mutator.io/docs/stryker-js/incremental/ · https://mutmut.readthedocs.io/en/latest/ · consulted 2026-11-01
- **Confidence:** [VERIFIED]
