#!/usr/bin/env bash
# Headless smoke run: walks the player across 40 chunks (config/smoke.json)
# and fails on stalls, gross frames, engine errors or script errors.
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="$(scripts/godot_bin.sh)" || exit 1
"$GODOT_BIN" --headless --path . --import >/dev/null 2>&1
LOG="$(mktemp)"
"$GODOT_BIN" --headless --path . -- --smoke 2>&1 | tee "$LOG"
STATUS=${PIPESTATUS[0]}
if grep -qE "SCRIPT ERROR|Parse Error|^ERROR:|leaked" "$LOG"; then
	echo "smoke.sh: errors or leaks in the log" >&2
	STATUS=1
fi
grep -q "SMOKE PASS" "$LOG" || STATUS=1
rm -f "$LOG"
exit "$STATUS"
