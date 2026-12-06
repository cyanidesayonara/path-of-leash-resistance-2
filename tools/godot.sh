#!/usr/bin/env bash
# Prints the Godot binary to use: $GODOT, else the one in godot/ (Windows),
# else the CI download. Every tool calls Godot through this.
set -euo pipefail
cd "$(dirname "$0")/.."
if [ -n "${GODOT:-}" ]; then echo "${GODOT}"; exit 0; fi
for g in godot/Godot_v4.7-stable_win64_console.exe ./Godot_v4.7-stable_linux.x86_64 godot/Godot_v4.7-stable_linux.x86_64; do
  if [ -x "$g" ] || [ -f "$g" ]; then echo "$g"; exit 0; fi
done
echo "no Godot 4.7 binary: set GODOT or put it in godot/" >&2
exit 1
