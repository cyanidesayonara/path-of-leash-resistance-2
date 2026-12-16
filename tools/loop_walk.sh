#!/usr/bin/env bash
# The whole loop, title to resume (backlog 52, docs/specs/loop.md): plays
# tools/loop_walk.gd headless with user:// in a throwaway folder, so the save,
# the last replay and the settings of the real game are never touched.
#   bash tools/loop_walk.sh
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="$(bash tools/godot.sh)"
home="$(mktemp -d)"
trap 'rm -rf "$home"' EXIT
APPDATA="$home" XDG_DATA_HOME="$home" timeout 300 "$GODOT_BIN" --headless --fixed-fps 60 \
  --path . -s tools/loop_walk.gd -- "$@"
