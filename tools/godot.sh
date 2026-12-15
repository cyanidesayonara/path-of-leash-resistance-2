#!/usr/bin/env bash
# Prints the Godot binary to use: $GODOT, else the one in godot/ (Windows),
# else the CI download. Every tool calls Godot through this.
set -euo pipefail
cd "$(dirname "$0")/.."
pick() {
  if [ -n "${GODOT:-}" ]; then echo "${GODOT}"; return 0; fi
  for g in godot/Godot_v4.7-stable_win64_console.exe ./Godot_v4.7-stable_linux.x86_64 godot/Godot_v4.7-stable_linux.x86_64; do
    if [ -x "$g" ] || [ -f "$g" ]; then echo "$g"; return 0; fi
  done
  return 1
}
if ! g="$(pick)"; then
  echo "no Godot 4.7 binary: set GODOT or put it in godot/" >&2
  exit 1
fi
# From PowerShell a bare `bash` may be WSL's: it would hand Windows Godot
# /mnt/c/... paths it cannot write (tests/tools/test_godot_sh.py). Linux
# Godot under WSL (or Docker's WSL2 backend) is fine.
case "$g" in
  *.exe|*.EXE)
    if uname -r | grep -qi microsoft; then
      echo "this is WSL's bash, which cannot run Windows Godot; use Git Bash:" >&2
      echo '  & "C:\Program Files\Git\bin\bash.exe" tools/<script>.sh' >&2
      exit 1
    fi ;;
esac
echo "$g"
