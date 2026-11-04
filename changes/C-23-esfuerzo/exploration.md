# Exploration — C-23-esfuerzo

Matrix accepted by delegation of Saúl Pérez (author), 2026-11-04 («Corre `/epe-autopilot` de punta a punta»). Measured on `main` at
894290d (0.5.1), macOS, bash 3.2 at `/bin/bash`, Claude Code on the machine. Baseline `make checks` here: 13 checks · 1326 ok · 1
WRONG, the WRONG being C-19 AC4.4 — **caused by this session's own environment** (`ORCH_ADVISOR=opus`, `ORCH_MODEL=sonnet` and
`ORCH_CLAUDE` exported by the launcher); with those unset, C-19 is 201/201. Every run of a check in this change unsets `ORCH_*`.

## Per criterion
| AC | State | Evidence |
|---|---|---|
| AC1 | 🟡 partial | `scripts/model-profile.py:22` `ECONOMY = {model, advisorModel}`: adding a key gets `FORCE`/`default` protection for free (`:127-146`). `show` (`:116-121`) prints only the two keys. `WARN` (`:24-40`) has no `CLAUDE_CODE_EFFORT_LEVEL`, and runs only for `economy`/`default` (`:123`). The success line (`:154-155`) names two keys. Neighbours: `changes/C-19-perfil-de-modelos/check.sh:40-55` greps `show` lines with `has` (substring), so extra lines are safe. |
| AC2 | 🟡 partial | `.claude/agents/browser-runner.md:5-6` has `model: haiku`, `maxTurns: 40`, no `effort`. Nothing validates agent frontmatter: `lint.py`, `skills-check.py` (skills only), `doctor.sh` (skills links only), `guard-tests.py` (role by `agent_type`, never reads the file) — grep 2026-11-04. |
| AC3 | ❌ new | `orchestrate.sh:311` writes `model=`, `advisor=`, `budget=` to the meta; `run_child` (`:253-255`) turns each into a flag. `resume` strips only `ended|branch_*|dirty|rc|pid|reported|run` (`:296`), so `effort=` survives. `brief_of` (`:343-346`) passes only lines starting `child|last tool|last text|RESULT|running|ended|the launcher|denied|checkout:|⚠️`. `orchestrate-progress.py` ignores `rate_limit_event`. Real shape (a transcript from another project, read-only): `{"type":"rate_limit_event","rate_limit_info":{…,"unifiedWindows":{"five_hour":{"utilization":0.13,…}}}}` — a **0–1 fraction**, so the line prints a percentage. |
| AC4 | ❌ new | `docs/models.md` (72 lines) has no effort; its header points at `memory/research/models-and-cost.md` for sources (76 lines), a citer. Official doc fetched 2026-11-04 (https://code.claude.com/docs/en/model-config): resolution order env > session (`/effort`, picker) > `--effort` > settings > model default (`medium` on Opus/Sonnet/Haiku 5.5); a subagent's `effort` applies while it runs, whatever the session, unless the env var is set; `max` accepted in neither settings key. Thariq Shihipar, https://claude.dev/blog/spending-your-effort, 2026-09-25: low/medium/high/max rule of thumb, **no xhigh guidance**. The four questions are the guide's (Fran Salazar's), not the article's. |
| AC5 | 🟡 partial | `epe-orchestrator/SKILL.md:97` names `ORCH_MODEL`/`ORCH_ADVISOR`, no effort; `brief.md` has no model line. |
| AC6 | ❌ new | `VERSION`, `harness.json:3` at 0.5.1; `changelog.d/` per change; C-22's check asserts only `≥ 0.5.1` (`C-22…/check.sh:263-264`). |
| AC7 | ✅ exists | `git diff` limits; verified by the check. |

## Not verifiable from here (kept as assumptions in the story)
The part of the official page that states per-model vs general precedence and the `modelSettings` key format sits in a reference
page the fetch did not reach; `CLAUDE_CONFIG_DIR` was not covered. The real-pass runs `claude -p "/effort status"` to compare.

## Citer inventory
`model-profile.py` output/`show`: C-19 check (substring greps), `docs/models.md`, `AGENTS.md`/`CLAUDE.md` mention it only by name.
`ORCH_*` list: `orchestrate.sh` header, SKILL.md, `docs/models.md:26`, C-17/C-19 checks (argv asserts: empty `ORCH_EFFORT` keeps them green).
`harness_version`: `VERSION`, `harness.json`, changelog.

## Constraints with an alternative
- A script default of `ORCH_EFFORT=medium` would hide a person's own level and break argv asserts → default lives in the skill.
- `show` resolving the model's default needs the account's model → says «the model's default» without naming it.
