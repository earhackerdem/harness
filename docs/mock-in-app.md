# The mock inside the real app

When the product already has a real frontend, do not build a parallel set of HTML pages: make **the mock be the
product**. The screen and its route are the real ones; only the network is simulated. What the person approves is the
code that will ship, and the backend is connected later without touching it.

Proved in `earhackerdem/GlobalHealth` (change `mock-en-la-app`, PR #53): a screen iterated three times from a phone,
approved, and then wired to the real API with the approved code untouched. Standalone HTML mocks stay the right tool
before there is any frontend (`docs/tracks.md`, «the mock-first loop»).

## The shape

1. **Simulate at the network layer, in dev only.** A dev-server middleware (in Vite: MSW run inside the dev server,
   loaded only when `VITE_MOCK=1` and only by `vite serve`) answers the API calls with **fictitious** fixtures. The
   components and the generated API client are the production ones. A public repo never gets real data.
2. **The review layer comes from the harness.** `python3 scripts/mock-feedback.py --capa-app REVISION.json` prints the
   same layer as for an HTML mock (feedback per section, capture order, data origin, «Copy feedback», «Approve
   mock»); the dev server injects it into the page. Only in mock mode.
3. **`REVISION.json` describes one screen:** `slug`, `version`, `cambios` (what changed since the last version),
   `ruta`, `captura` (the URL to screenshot, optional), `secciones` (`id`, `titulo`, `tipo`) and `codigo`.
4. **The approval is tied to the code, not to the calendar.** `make`-style recipe in the project:
   `python3 scripts/mock-feedback.py --aprobar-app REVISION.json --por "<name>"` writes `<slug>.aprobado.md` with the
   commit, screenshots and the sha256 of the files listed in `codigo`. Change one of them and the approval expires
   (`make track-check` says so); commits elsewhere (the backend) do not expire it. List exactly the files the
   screen is made of: too wide and every unrelated edit asks for a new approval; too narrow and a change slips by.
   The screenshots come from `frontend/mock/screenshots.mjs <route> <folder>`, which the project provides.
5. **The order does not change:** mock → the person approves → backend and robust tests.

## What went wrong the first time (do these from the start)

- **Review it adversarially before saying «mergeable».** `/epe-4-review` on the first version found 8 high issues the
  author had not seen (a summary that dropped safety data, an exclusion that leaked through free text, a link that kept
  serving deleted data). Say «ready» only after it, and name what is left as debt.
- **A dev server on the LAN is a file server.** `host: true` (to review from a phone) served the e2e auth state
  (`/playwright/.auth/user.json`, a superuser token) and any workspace file through `/@fs/`. Restrict `server.fs.allow`
  and test that those paths answer 403 from the LAN address, not only from localhost.
- **The production build must not carry the mock.** Add a check that builds with `VITE_MOCK=1` on purpose (the worst
  case) and fails if the output holds MSW, fixture strings or the review layer, and run it in CI: a check nobody runs
  protects nothing.
- **Tokens in the mock are random** like the real ones, not fixed strings the reviewer may start to rely on.
- **Plain `http` has no `navigator.clipboard`** (a phone on the LAN, a CI browser): the copy button needs a fallback
  (`document.execCommand("copy")`), and its test must force that path to be deterministic.
- **A QR code is drawn on the client.** A QR image service would receive the link, and the secret with it.

## The gate (C-36)

Turn it on in `harness.json`, with the folders that hold screens and simulated data:

```json
"mock": {"paths": ["frontend/"]}
```

The active change's plan then declares `Screens: <path to the REVISION.json>` or `Screens: none — <reason>`. Until the
person approves, `gate-plan.py` and the `pre-commit` hook refuse every `code` path outside `mock.paths`, in both
profiles; the screens themselves need no approved plan yet.

- **Who opens it:** the person, writing «apruebo el mock <slug>» / «I approve mock <slug>» (the review layer's «Approve
  mock» button copies that text) or «sin mock» / «without mock», as the whole message: short courtesies are fine
  («genial, apruebo el mock x»); a question, a negation, a condition, a quotation or any other request in the same
  message records nothing, and the hook says so. The same holds for «plan approved». «sin mock» may also close an
  `/epe-autopilot` request, set off by a comma or a period; it then belongs to the first change it reaches. A
  `<slug>.aprobado.md` written by the agent opens nothing.
- **Changing screens afterwards** closes nothing: `make validation-check` lists the files of `codigo` that differ from
  what was approved, for the PR.
- **Limits:** a line pasted alone counts as written by the person; with no active change (or an archived one) the gate does not apply; a backend-only change writes `Screens: none`; in a second
  worktree the approval is written in a session of that worktree.
