#!/usr/bin/env bash
# C-15: reproducible check that an arrived meta-improvement is flagged (doctor/memory-check lead) and listed by the update.
# Usage: check.sh <harness root>. Exits 1 if any case is wrong.
set -u
R=$(cd "$1" && pwd); fail=0
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
P="$T/p"; mkdir -p "$P/memory/meta-improvements" "$P/.agents"
printf '{"harness_version": "0.4.3"}\n' > "$P/harness.json"
printf '{"harness_version": "0.4.2", "files": {}}\n' > "$P/.agents/harness-manifest.json"
m() { printf -- '---\ndate: 2026-10-30\nstatus: %s\n---\n\n%s\n\n**Why:** %s\n\n**%s:** %s\n' "$2" "$1" "$3" "$4" "$5" > "$P/memory/meta-improvements/$1.md"; }
m llegada        accepted "a skill"            "Dónde vive"     "en la madre como C-14 (PR #8, 0.4.3)."
m vieja          proposed "a hook"             "Where it lives" "0.4.1, changes/C-12."
m futura         proposed "since 0.4.0 the hook warns" "Where it lives" "0.5.0 (upstream PR open)."
m sin-donde      proposed "nothing yet, 0.3.0 mentioned" "Note" "none"
m ya-aplicada    applied  "done"               "Where it lives" "0.4.3."
m rechazada      rejected "no"                 "Where it lives" "0.4.2."
m por-c          accepted "c only"             "Where it lives" "upstream as C-99."
leads=$(cd "$P" && python3 -c "import sys; sys.path.insert(0, '$R/.claude/hooks'); import _memory
for w, msg in _memory.problems('.'): print(w, '|', msg)" 2>&1)
has() { printf '%s\n' "$leads" | grep -q "$1.md.*applied"; }
if has llegada; then ok "AC1 accepted citing the installed 0.4.3 → lead"; else no "AC1 accepted citing the installed 0.4.3 → lead"; fi
if has vieja; then ok "AC1 proposed citing an older 0.4.1 → lead"; else no "AC1 proposed citing an older 0.4.1 → lead"; fi
for f in futura sin-donde ya-aplicada rechazada; do if has $f; then no "AC2 no lead for $f"; else ok "AC2 no lead for $f"; fi; done
if has por-c; then no "AC3 C-99 alone without a template: no lead in doctor"; else ok "AC3 C-99 alone without a template: no lead in doctor"; fi
mkdir -p "$T/tpl/changes/C-99-x" "$T/tpl/.agents"
arr=$(python3 -c "import sys; sys.path.insert(0, '$R/.claude/hooks'); import _memory
print(' '.join(sorted(w for w, _ in _memory.meta_arrived('$P', '0.4.2', template='$T/tpl'))))" 2>&1)
case "$arr" in *por-c.md*) ok "AC3 C-99 present in the template → arrived";; *) no "AC3 C-99 present in the template → arrived ($arr)";; esac
case "$arr" in *llegada.md*) no "AC3 against 0.4.2 the 0.4.3 entry has not arrived yet";; *) ok "AC3 against 0.4.2 the 0.4.3 entry has not arrived yet";; esac
out=$(python3 "$R/scripts/harness-sync.py" status --root "$P" --src "$R" 2>&1)
if printf '%s\n' "$out" | grep -q "same PR" && printf '%s\n' "$out" | grep -q "llegada.md"; then ok "AC4 the update lists it for this same PR"; else no "AC4 the update lists it for this same PR"; fi
for f in AGENTS.md memory/meta-improvements/README.md docs/updating.md .agents/skills/epe-0-new/templates/common/memory/meta-improvements/README.md; do
  if grep -qi "same PR" "$R/$f"; then ok "AC5 rule in $f"; else no "AC5 rule in $f"; fi
done
exit $fail
