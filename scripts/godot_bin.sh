#!/usr/bin/env bash
# Finds the Godot binary: $GODOT if set, else the macOS app, else `godot` on PATH.
if [ -n "${GODOT:-}" ]; then
	echo "$GODOT"
elif [ -x "/Applications/Godot.app/Contents/MacOS/Godot" ]; then
	echo "/Applications/Godot.app/Contents/MacOS/Godot"
else
	command -v godot || { echo "Godot not found: install Godot $(cat "$(dirname "$0")/../GODOT_VERSION") or set GODOT" >&2; exit 1; }
fi
