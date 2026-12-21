#!/usr/bin/env bash
# M0.5 look test: renders the start area of seed 42 in 3D from every camera
# angle in config/look_test.json, one PNG per angle, into a folder.
# Usage: scripts/look_test.sh [out_dir] [extra flags, e.g. --angle=b_iso45 --lowres]
# Opens a window for a few seconds per run (needs a real renderer).
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="$(scripts/godot_bin.sh)"
OUT_ARG="${1:-look_test_out}"
mkdir -p "$OUT_ARG"
OUT="$(cd "$OUT_ARG" && pwd)"
shift || true
scripts/import.sh "$GODOT_BIN"
"$GODOT_BIN" --path . res://lookdev/look_test.tscn -- --out="$OUT" "$@"
