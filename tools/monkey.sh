#!/usr/bin/env bash
# The overlay and key monkey (backlog T12, docs/specs/overlays.md): plays
# tools/monkey.gd headless with user:// in a throwaway folder, so the save,
# the last replay and the settings of the real game are never touched.
#   bash tools/monkey.sh --monkey-seed=3 --presses=300 [--monkey-mode=standalone]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="$(bash tools/godot.sh)"
home="$(mktemp -d)"
trap 'rm -rf "$home"' EXIT
APPDATA="$home" XDG_DATA_HOME="$home" timeout 300 "$GODOT_BIN" --headless --fixed-fps 60 \
  --path . -s tools/monkey.gd -- "$@"
