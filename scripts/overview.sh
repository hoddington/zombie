#!/usr/bin/env bash
# Writes a 20x20-chunk overview PNG for a seed: scripts/overview.sh 42 [out.png]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="$(scripts/godot_bin.sh)"
SEED="${1:-1}"
OUT="$(cd "$(dirname "${2:-overview_$SEED.png}")" && pwd)/$(basename "${2:-overview_$SEED.png}")"
"$GODOT_BIN" --headless --path . --import >/dev/null 2>&1
"$GODOT_BIN" --headless --path . -s res://debug/overview_cli.gd -- --seed="$SEED" --out="$OUT"
