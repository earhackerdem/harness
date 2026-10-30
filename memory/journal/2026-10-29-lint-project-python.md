---
date: 2026-10-29
---

# C-12: lint.py compiles with the project's Python

**Who and intent:** Saúl Pérez (author). The `perfil-trabajo` implementer in GlobalHealth hit a false «py_compile
FAILED» on every edit of `profile.py` (PEP 758 under 3.14, hook on the system 3.9). The item had been in this repo's
inbox since 2026-10-20. Saúl Pérez chose to fix it before the Android work («Sí, antes de Android»).

**What was done:** `lint.py` now picks its interpreter in this order:
- `harness.json → python`;
- else the nearest `.venv` between the edited file and the project root;
- else the interpreter running the hook, as before.

The AGENTS.md repo map and the CLAUDE.md hook table mention the key. The version is now 0.4.1.

**Verification:**
- `check.sh`: 4 WRONG before, 9/9 after.
- C-10 check: 11/11.
- `make doctor`: clean.
- On GlobalHealth `profile.py`: exit 2 before, exit 0 after.

**Debt:** none. `uv run python` was left out on purpose: it can sync an environment inside a hook.
