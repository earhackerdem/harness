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
# revisión (H1-H3): el formato que escribe memory-migrate, punto final, varias líneas, viñeta debajo, dos puntos fuera del negrito
w() { printf -- '---\ndate: 2026-10-30\nstatus: accepted\n---\n\n%s\n\n**Why:** x\n\n%b\n' "$1" "$2" > "$P/memory/meta-improvements/$1.md"; }
w migrada      "**Where it lives (PR, file):** mother C-13, shipped in 0.4.2."
w dos-lineas   "**Where it lives:** the mother, see\nharness 0.4.2 and its check"
w vinetas      "**Where it lives:**\n- 0.4.2\n- changes/C-13"
w fuera        "**Where it lives**: 0.4.2"
w otro-campo   "**Where it lives:** pending upstream\n**Note:** the old hook dates from 0.4.0"
leads=$(cd "$P" && python3 -c "import sys; sys.path.insert(0, '$R/.claude/hooks'); import _memory
for w, msg in _memory.problems('.'): print(w, '|', msg)" 2>&1)
has() { printf '%s\n' "$leads" | grep -q "$1.md.*applied"; }
if has llegada; then ok "AC1 accepted citing the installed 0.4.3 → lead"; else no "AC1 accepted citing the installed 0.4.3 → lead"; fi
if has vieja; then ok "AC1 proposed citing an older 0.4.1 → lead"; else no "AC1 proposed citing an older 0.4.1 → lead"; fi
for f in futura sin-donde ya-aplicada rechazada; do if has $f; then no "AC2 no lead for $f"; else ok "AC2 no lead for $f"; fi; done
for f in migrada dos-lineas vinetas fuera; do if has $f; then ok "AC1 lead for the $f format"; else no "AC1 lead for the $f format"; fi; done
if has otro-campo; then no "AC2 a version in the NEXT field does not count"; else ok "AC2 a version in the NEXT field does not count"; fi
if has por-c; then no "AC3 C-99 alone without a template: no lead in doctor"; else ok "AC3 C-99 alone without a template: no lead in doctor"; fi
mkdir -p "$T/tpl/changes/C-99-x" "$T/tpl/.agents"
arr=$(python3 -c "import sys; sys.path.insert(0, '$R/.claude/hooks'); import _memory
print(' '.join(sorted(w for w, _ in _memory.meta_arrived('$P', '0.4.2', template='$T/tpl'))))" 2>&1)
case "$arr" in *por-c.md*) ok "AC3 C-99 present in the template → arrived";; *) no "AC3 C-99 present in the template → arrived ($arr)";; esac
case "$arr" in *llegada.md*) no "AC3 against 0.4.2 the 0.4.3 entry has not arrived yet";; *) ok "AC3 against 0.4.2 the 0.4.3 entry has not arrived yet";; esac
# revisión (H4): un C-NN que el proyecto tiene en su propio changes/ no es del template
mkdir -p "$P/changes/C-02-hook-local"
printf -- '---\ndate: 2026-10-30\nstatus: proposed\n---\n\nlocal\n\n**Where it lives:** this repo, changes/C-02-hook-local/.\n' > "$P/memory/meta-improvements/local.md"
mkdir -p "$T/tpl/changes/C-02-otra"
arr2=$(python3 -c "import sys; sys.path.insert(0, '$R/.claude/hooks'); import _memory
print(' '.join(sorted(w for w, _ in _memory.meta_arrived('$P', '0.4.2', template='$T/tpl'))))" 2>&1)
case "$arr2" in *local.md*) no "AC3 a C-NN of the project's own changes/ is not the template's";; *) ok "AC3 a C-NN of the project's own changes/ is not the template's";; esac
out=$(python3 "$R/scripts/harness-sync.py" status --root "$P" --src "$R" 2>&1)
if printf '%s\n' "$out" | grep -q "same PR" && printf '%s\n' "$out" | grep -q "llegada.md"; then ok "AC4 the update lists it for this same PR"; else no "AC4 the update lists it for this same PR"; fi
# revisión (H5, H7): el camino de update lo dice al final y una entrada ilegible no tumba la actualización
printf -- '---\ndate: 2026-10-30\nstatus: proposed\n---\n\nlatin \xf3\n' > "$P/memory/meta-improvements/latin1.md"
up=$(python3 "$R/scripts/harness-sync.py" update --root "$P" --src "$R" 2>&1); rc=$?
if printf '%s\n' "$up" | grep -q "Traceback"; then no "AC4 update survives an unreadable entry"; else ok "AC4 update survives an unreadable entry"; fi
if printf '%s\n' "$up" | grep -q "marked \`applied\` in the same PR"; then ok "AC4 update ends saying it (same PR)"; else no "AC4 update ends saying it (same PR)"; fi
for f in AGENTS.md memory/meta-improvements/README.md docs/updating.md .agents/skills/epe-0-new/templates/common/memory/meta-improvements/README.md; do
  if grep -qi "same PR" "$R/$f"; then ok "AC5 rule in $f"; else no "AC5 rule in $f"; fi
done
exit $fail
