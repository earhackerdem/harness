#!/usr/bin/env bash
# C-33: black-box tests of the Antigravity adapter written by an independent `tester` from the contract alone (126 cases).
# Usage: check.sh <harness root>     Exits 1 on any failure.
set -u
R=$(cd "$1" && pwd)
cd "$R/changes/C-33-antigravity-huecos" || exit 1
if python3 -m unittest -q test_adapter >/dev/null 2>&1; then echo "ok     C-33 test_adapter (126 black-box cases)"; else echo "WRONG  C-33 test_adapter"; exit 1; fi
