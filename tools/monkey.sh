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
# A run that ends without a verdict line quit some other way (a quit button
# it should never press): that is a failure, not a pass.
status=0
APPDATA="$home" XDG_DATA_HOME="$home" timeout 300 "$GODOT_BIN" --headless --fixed-fps 60 \
  --path . -s tools/monkey.gd -- "$@" 2>&1 | tee "$home/out.log" || status=$?
if [ "$status" -eq 0 ] && ! grep -q "^monkey OK" "$home/out.log"; then
  echo "monkey FAIL: the run ended without a verdict (something quit the game)"
  status=1
fi
exit "$status"
