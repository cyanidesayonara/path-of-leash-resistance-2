#!/usr/bin/env bash
# The leash lab (docs/specs/leash.md, Measuring it): every scripted leash
# scenario, measured. Writes out/leash/report.md, summary.json and a
# per-tick CSV per scenario.
#   bash tools/leash_lab.sh [scenario]
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="$(bash tools/godot.sh)" || exit 1
out="$(pwd)/out/leash"
mkdir -p "${out}"
timeout 300 "${GODOT}" --headless --path . --import >/dev/null 2>&1
only=()
[ $# -ge 1 ] && only=(--only="$1")
timeout 600 "${GODOT}" --headless --path . -s tools/leash_lab.gd -- --out="${out}" "${only[@]}"   2>&1 | tee "${out}/lab.log" | grep -vE '^Godot Engine|^$'
if grep -qE 'SCRIPT ERROR|Parse Error|Failed to load script' "${out}/lab.log"; then
  echo "LEASH LAB FAILED: script errors in ${out}/lab.log"
  exit 1
fi
echo "report: ${out}/report.md"
