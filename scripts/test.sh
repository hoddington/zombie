#!/usr/bin/env bash
# Runs the GUT unit tests headless. Fails on any failing test or script error.
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="$(scripts/godot_bin.sh)" || exit 1
"$GODOT_BIN" --headless --path . --import >/dev/null 2>&1
LOG="$(mktemp)"
"$GODOT_BIN" --headless --path . -s res://addons/gut/gut_cmdln.gd 2>&1 | tee "$LOG"
STATUS=${PIPESTATUS[0]}
if grep -qE "SCRIPT ERROR|Parse Error" "$LOG"; then
	echo "test.sh: script errors in the log" >&2
	STATUS=1
fi
rm -f "$LOG"
exit "$STATUS"
