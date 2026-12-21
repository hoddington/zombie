#!/usr/bin/env bash
# Starts the game. Optional seed: scripts/run.sh 42
# Optional start tile after the seed: scripts/run.sh 42 -40,170 (a forest on seed 42)
# Extra Godot flags (used by CI): GODOT_RUN_FLAGS="--headless --quit-after 300"
# Must run on macOS's /bin/bash 3.2: no arrays under set -u (an empty array
# counts as unbound there), no bash 4 features. CI checks this on macOS.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="$(scripts/godot_bin.sh)"
scripts/import.sh "$GODOT_BIN"
FLAGS="${GODOT_RUN_FLAGS:-}"
# FLAGS is split into words on purpose.
if [ $# -gt 1 ]; then
	"$GODOT_BIN" --path . $FLAGS -- --seed="$1" --at="$2"
elif [ $# -gt 0 ]; then
	"$GODOT_BIN" --path . $FLAGS -- --seed="$1"
else
	"$GODOT_BIN" --path . $FLAGS
fi
