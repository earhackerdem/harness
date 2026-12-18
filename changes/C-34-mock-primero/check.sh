#!/usr/bin/env bash
# C-34: mock-primero and the mock inside the app, in the template.
# Usage: check.sh <harness root>     Exits 1 on any failure.
set -u
R=$(cd "$1" && pwd); fail=0
ok() { echo "ok     $1"; }; no() { echo "WRONG  $1"; fail=1; }
has() { case "$2" in *"$3"*) ok "$1" ;; *) no "$1 (missing: $3)" ;; esac; }

# AC1, AC3: the review layer, the approval and its fingerprint (the script's own tests)
if python3 "$R/scripts/test_mock_feedback.py" >/dev/null 2>&1; then ok "AC1 AC3 test_mock_feedback.py"; else no "AC1 AC3 test_mock_feedback.py"; fi

# AC1, AC2: the make targets, and that an exported name is not an approval
out=$(cd "$R" && make -n mock-feedback FILE=product/prototipos/x.html 2>&1)
has "AC1 make mock-feedback runs the layer" "$out" "scripts/mock-feedback.py"
out=$(cd "$R" && APROBADO_POR="Exported Name" make -n mock-aprobar FILE=product/prototipos/x.html 2>&1)
has "AC2 an exported APROBADO_POR does not count" "$out" '--por ""'
out=$(cd "$R" && make -n mock-aprobar FILE=product/prototipos/x.html APROBADO_POR="Test Person" 2>&1)
has "AC2 on the command line it does" "$out" '--por "$APROBADO_POR"'

# AC4: a project's own targets (project.mk) count as targets
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir -p "$T/scripts" "$T/.agents/skills/demo" "$T/.claude/skills"
cp "$R/scripts/skills-check.py" "$T/scripts/"
printf 'help:\n\t@true\n-include project.mk\n' > "$T/Makefile"
printf 'front-mock:\n\t@true\n' > "$T/project.mk"
printf -- '---\nname: demo\ndescription: demo\n---\nRun `make front-mock`.\n' > "$T/.agents/skills/demo/SKILL.md"
ln -s ../../.agents/skills/demo "$T/.claude/skills/demo"
out=$(python3 "$T/scripts/skills-check.py" 2>&1); rc=$?
[ "$rc" = 0 ] && ok "AC4 a make target of project.mk is not an error" || no "AC4 project.mk target (rc $rc: $out)"
rm "$T/project.mk"
out=$(python3 "$T/scripts/skills-check.py" 2>&1); rc=$?
[ "$rc" = 1 ] && has "AC4 without it, it is" "$out" "front-mock" || no "AC4 missing target (rc $rc: $out)"

# AC5: the docs and the skill
[ -f "$R/docs/mock-in-app.md" ] && ok "AC5 docs/mock-in-app.md" || no "AC5 docs/mock-in-app.md"
has "AC5 tracks.md links it" "$(cat "$R/docs/tracks.md")" "docs/mock-in-app.md"
has "AC5 product-discovery asks for data-seccion" "$(cat "$R/.agents/skills/product-discovery/SKILL.md")" "data-seccion"
has "AC5 design-prompt asks for the marks" "$(cat "$R/scripts/design-prompt.py")" "data-seccion"
exit $fail
