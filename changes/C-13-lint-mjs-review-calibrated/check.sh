#!/usr/bin/env bash
# C-13: reproducible check that lint.py runs `node --check` on .js/.mjs under the gated paths and stays silent without
# node. Usage: check.sh <hooks-dir>. Exits 1 if any case is wrong, 2 if node is missing (the check itself needs it).
set -u
HOOKS=$(cd "$1" && pwd)
command -v node >/dev/null || { echo "needs node in PATH"; exit 2; }
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
git init -q -b main "$T/p" && cd "$T/p"
mkdir -p src scripts/captura docs
printf '{"code":["src/"]}\n' > harness.json
printf 'export const a = 1;\nconsole.log(a);\n' > src/ok.mjs
printf 'export const a = ;\n' > src/bad.mjs
printf 'function f( {\n' > scripts/captura/bad.js
printf 'const x = 1;\n' > scripts/captura/ok.cjs
printf 'export const a = ;\n' > docs/bad.mjs
fail=0
lint() {  # lint <label> <expected pass|BLOCK> <file> [PATH override]
  local got
  printf '{"tool_name":"Write","tool_input":{"file_path":"%s"},"cwd":"%s"}' "$T/p/$3" "$T/p" \
    | PATH="${4:-$PATH}" python3 "$HOOKS/lint.py" >/dev/null 2>&1 && got=pass || got=BLOCK
  [ "$got" = "$2" ] && mark=ok || { mark=WRONG; fail=1; }
  printf '%-6s %-62s expected %-5s got %s\n' "$mark" "$1" "$2" "$got"
}
lint "AC1 broken .mjs under code/"                          BLOCK src/bad.mjs
lint "AC1 broken .js under the agentic layer (scripts/)"    BLOCK scripts/captura/bad.js
lint "AC2 valid .mjs under code/"                           pass  src/ok.mjs
lint "AC2 valid .cjs under scripts/"                        pass  scripts/captura/ok.cjs
lint "AC4 broken .mjs outside the gated paths (docs/)"      pass  docs/bad.mjs
# AC3: a PATH with python3 but without node
NOPY=$(mktemp -d); ln -s "$(command -v python3)" "$NOPY/python3"; ln -s "$(command -v bash)" "$NOPY/bash"
lint "AC3 broken .mjs with no node in PATH: silent"         pass  src/bad.mjs "$NOPY"
rm -rf "$NOPY"
exit $fail
