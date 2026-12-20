#!/usr/bin/env bash
# Starts the game. Optional seed: scripts/run.sh 42
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="$(scripts/godot_bin.sh)"
if [ $# -gt 0 ]; then
	"$GODOT_BIN" --path . -- --seed="$1"
else
	"$GODOT_BIN" --path .
fi
