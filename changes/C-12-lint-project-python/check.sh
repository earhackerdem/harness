#!/usr/bin/env bash
# C-12: reproducible check that lint.py compiles with the project's interpreter. Usage: check.sh <hooks-dir>
# Needs a Python >= 3.10 that accepts PEP 758 (PY_NEW, default: `uv python find 3.14`) and runs the hook with the
# system python3 (older), which is the situation seen in GlobalHealth. Exits 1 if any case is wrong.
set -u
HOOKS=$(cd "$1" && pwd)
PY_NEW=${PY_NEW:-$(uv python find 3.14 2>/dev/null)}
[ -x "$PY_NEW" ] || { echo "needs a Python 3.14 (set PY_NEW)"; exit 2; }
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
git init -q -b main "$T/p" && cd "$T/p"
mkdir -p src/pkg
printf '{"code":["src/"]}\n' > harness.json
printf 'try:\n    pass\nexcept ValueError, TypeError:\n    pass\n' > src/pkg/pep758.py
printf 'def broken(:\n' > src/pkg/bad.py
printf 'x = 1\n' > src/pkg/ok.py
fail=0
lint() {  # lint <label> <expected pass|BLOCK> <file>
  local got
  printf '{"tool_name":"Write","tool_input":{"file_path":"%s"},"cwd":"%s"}' "$3" "$T/p" \
    | python3 "$HOOKS/lint.py" >/dev/null 2>&1 && got=pass || got=BLOCK
  [ "$got" = "$2" ] && mark=ok || { mark=WRONG; fail=1; }
  printf '%-6s %-64s expected %-5s got %s\n' "$mark" "$1" "$2" "$got"
}
lint "AC4 no project interpreter: 3.14-only syntax under the hook's python" BLOCK src/pkg/pep758.py
lint "AC4 no project interpreter: valid old syntax"                    pass  src/pkg/ok.py
mkdir -p .venv/bin && ln -s "$PY_NEW" .venv/bin/python
lint "AC1 root .venv (3.14): PEP 758 passes"                           pass  src/pkg/pep758.py
lint "AC2 root .venv: a real syntax error still blocks"                BLOCK src/pkg/bad.py
rm -rf .venv && mkdir -p src/.venv/bin && ln -s "$PY_NEW" src/.venv/bin/python
lint "AC1 nested .venv between the file and the root"                 pass  src/pkg/pep758.py
rm -rf src/.venv
printf '{"code":["src/"],"python":"%s"}\n' "$PY_NEW" > harness.json
lint "AC3 harness.json python (absolute)"                              pass  src/pkg/pep758.py
mkdir -p tools && ln -s "$PY_NEW" tools/py && printf '{"code":["src/"],"python":"tools/py"}\n' > harness.json
lint "AC3 harness.json python (relative to the root)"                  pass  src/pkg/pep758.py
printf '{"code":["src/"],"python":"nope/python"}\n' > harness.json
lint "AC5 python key that does not exist: falls back (hook's python)"   BLOCK src/pkg/pep758.py
lint "AC5 same, and a valid file still passes"                         pass  src/pkg/ok.py
exit $fail
