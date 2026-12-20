#!/usr/bin/env bash
# Starts the game. Optional seed: scripts/run.sh 42
# Extra Godot flags (used by CI): GODOT_RUN_FLAGS="--headless --quit-after 300"
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="$(scripts/godot_bin.sh)"
scripts/import.sh "$GODOT_BIN"
read -r -a EXTRA <<< "${GODOT_RUN_FLAGS:-}"
if [ $# -gt 0 ]; then
	"$GODOT_BIN" --path . "${EXTRA[@]}" -- --seed="$1"
else
	"$GODOT_BIN" --path . "${EXTRA[@]}"
fi
