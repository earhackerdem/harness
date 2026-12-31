#!/usr/bin/env bash
# make install-hooks — installs the local git hooks:
#   commit-msg  always: appends the provenance trailers (C-26). Never blocks a commit.
#   pre-commit  unless a foreign one is there: the plan gate on staged `code` (scripts/precommit-gate.py, C-35).
#   pre-push    only when the project has a prek config (prek.toml or .pre-commit-config.yaml): prek over the diff vs the base branch.
#               Without a config the gate cannot run and would fail EVERY push (measured 2026-11-06), so it is not installed, and a
#               pre-push this script installed earlier is removed (C-27). A pre-push someone else wrote is never touched.
# Lesson from origin (GlobalHealth 2026-10): three CI pre-commit failures were pushes without a local prek pass.
set -euo pipefail
ROOT="$(git rev-parse --show-toplevel)"
HOOKS="$(git -C "$ROOT" rev-parse --path-format=absolute --git-path hooks)"  # the common dir: right in a worktree too
mkdir -p "$HOOKS"
MARK="Installed by 'make install-hooks'"

cat > "$HOOKS/commit-msg" <<'EOF'
#!/usr/bin/env bash
# Installed by 'make install-hooks' (C-26). Appends the provenance trailers (Harness, Profile, Flow, Agent, Model, Effort). Never blocks a commit.
[ -f scripts/commit-trailers.py ] && python3 scripts/commit-trailers.py add "$1" || true
exit 0
EOF
chmod +x "$HOOKS/commit-msg"
echo "✓ commit-msg hook installed: every commit gets its provenance trailers (make provenance reads them)"

# pre-commit (C-35, 2026-12-21): the plan gate at commit time. gate-plan.py only sees Edit/Write; git sees whatever the
# shell wrote. Ours (marked) is rewritten on every run; a pre-commit someone else wrote (prek, husky…) is never touched.
if [ -f "$HOOKS/pre-commit" ] && ! grep -qF "$MARK" "$HOOKS/pre-commit"; then
  echo "· a pre-commit hook not installed by 'make install-hooks' is already there: left as is, so the plan gate is not"
  echo "  installed. To get it, call 'python3 scripts/precommit-gate.py' from that hook (exit 1 refuses the commit)."
else
  cat > "$HOOKS/pre-commit" <<EOF
#!/usr/bin/env bash
# $MARK (C-35). The plan gate at commit time: staged code without an approved plan (gate-plan's rule) is refused
# under the supervised profile and warned under autonomous. Never blocks without code staged, nor on its own error.
[ -f scripts/precommit-gate.py ] && command -v python3 >/dev/null 2>&1 || exit 0
python3 scripts/precommit-gate.py
[ \$? -eq 1 ] && exit 1
exit 0
EOF
  chmod +x "$HOOKS/pre-commit"
  echo "✓ pre-commit hook installed: staged code needs an approved plan (refused under supervised, warned under autonomous)"
fi

if [ -f "$ROOT/prek.toml" ] || [ -f "$ROOT/.pre-commit-config.yaml" ]; then
  BASE="$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||' || true)"
  BASE="${BASE:-main}"
  cat > "$HOOKS/pre-push" <<EOF
#!/usr/bin/env bash
# $MARK. Runs prek over the diff vs the base branch. Bypass: git push --no-verify
set -euo pipefail
base="origin/$BASE"
git rev-parse --verify -q "\$base" >/dev/null 2>&1 || base="$BASE"
# under harness.json → branch_flow the base is the dev branch (main for hotfix/*), asked at push time (C-20)
flow=\$(python3 scripts/branch-flow.py base --ref --flow-only 2>/dev/null || true)
[ -n "\$flow" ] && base="\$flow"
files=\$(git diff --name-only "\$base"...HEAD | tr '\n' ' ')
[ -z "\${files// /}" ] && exit 0
uvx prek run --files \$files
EOF
  chmod +x "$HOOKS/pre-push"
  echo "✓ pre-push gate installed (prek over the diff vs $BASE; bypass with --no-verify)"
  echo "  After a red gate: hooks auto-fix the working tree — run 'git status' and commit the fixes BEFORE retrying."
elif [ -f "$HOOKS/pre-push" ] && grep -qF "$MARK" "$HOOKS/pre-push"; then
  rm -f "$HOOKS/pre-push"
  echo "✓ removed the pre-push gate an earlier 'make install-hooks' put here: this project has no prek config, so it would fail every push"
else
  echo "· no prek.toml or .pre-commit-config.yaml: pre-push gate not installed (it would fail every push)"
fi
