#!/usr/bin/env bash
# Imports the project headless, which also rebuilds Godot's class_name cache
# (.godot/global_script_class_cache.cfg). Without it, a fresh clone or a pull
# that adds new scripts fails with "Could not find type ..." parse errors.
# Takes a few seconds. Usage: scripts/import.sh /path/to/godot
set -uo pipefail
cd "$(dirname "$0")/.."
LOG="$(mktemp)"
if ! "$1" --headless --path . --import >"$LOG" 2>&1; then
	cat "$LOG" >&2
	rm -f "$LOG"
	echo "import.sh: Godot import failed" >&2
	exit 1
fi
rm -f "$LOG"
