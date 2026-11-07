# 2026-11-07 — The harness in Antigravity (C-29)

**Who:** Saúl Pérez (author) asked; the agent measured and built.
**Intent:** make hooks and agents work in Antigravity as in Claude Code, from one source.
**What was done:** three `agy` 1.5.2 probes in a scratch folder (payloads, exit codes, empty stdout, cwd, role marker, injection), an adapter that translates both ways and runs the existing hooks, a generator for `.agents/`, docs, release 0.5.8.
**Verification:** `changes/C-29-antigravity-paridad/check.sh` and a live `agy` run: see `evidence.md`.
**Declared debt:** see the plan; the IDE is the last gate.
