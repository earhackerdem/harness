# Evidence C-40 (2026-12-31)

- Red first: commit `test(C-40)`, 8 ok · 5 WRONG.
- `check.sh .`: 13 ok · 0 WRONG (AC1–AC5; real hook, local bare remote, fake `gh`).
- `make checks`: 30 checks · 2571 ok · 2 WRONG, both C-12 AC4/AC5, which already fail on `main`.
- Not run: the hook inside Cursor, Copilot or Antigravity; a real `gh` answering at close.
- No independent review yet.
