#!/usr/bin/env bash
# The mission bots (backlog T13, tests/lib/mission_bot.gd): plays each
# mission with its bot headless, with user:// in a throwaway folder.
#   bash tools/mission_bots.sh [--mission=<id>] [--seeds=0,1,2] [--break] [--trace]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="$(bash tools/godot.sh)"
home="$(mktemp -d)"
trap 'rm -rf "$home"' EXIT
# a whole Llista (data/llista) takes longer than a walk
APPDATA="$home" XDG_DATA_HOME="$home" timeout "${POLR2_BOTS_TIMEOUT:-2400}" "$GODOT_BIN" --headless \
  --path . -s tools/mission_bots.gd -- "$@"
