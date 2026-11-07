# Evidence — C-28-flujo-harness-update

| AC | Test | Result |
|---|---|---|
| AC1 | `status` on a fresh repo writes no stamp; `update` leaves `flow = harness-update`, and brought `stamp.py` itself | ok (3) |
| AC2 | a real commit through the installed `commit-msg` hook (`HARNESS_AGENT` set) carries `Flow: harness-update`; a later update takes the flow back from `fix` | ok (2) |
| AC3 | `declare_flow` swallows exceptions and has a timeout | ok, but by reading the function: a text check, weaker than a behavior test |
| AC4–AC6 | docs, call site, release, `.PHONY`, private-name grep | ok |

- `check.sh` → 15 ok · 0 WRONG; against 0.5.6 (`main`) 12 WRONG (red). `make checks` → 19 checks · 1659 ok · 0 WRONG. C-27's release asserts are now «0.5.6 or later».
- Not verified: an update run from inside a Claude session whose stamp file is fresh end to end (the fixture uses the environment override for the agent).
