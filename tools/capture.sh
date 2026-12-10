#!/usr/bin/env bash
# One command: play a drive in a real window, then build its contact sheet
# and budget report.
#   bash tools/capture.sh [drive] [--gpu-index N] [--size WxH] [--target high|low]
#                         [--renderer forward_plus|mobile]
# drive defaults to test_street (tools/drives/<drive>.json). Output goes to
# out/capture/<drive>/: shots, report.json, sheet.png, budget.md.
# Low-end check (DECISIONS.md 14): --gpu-index 1 --size 1280x800 --target low
# (which index is the integrated GPU depends on the machine; Godot prints it).
set -uo pipefail
cd "$(dirname "$0")/.."
DRIVE="test_street"
GPU=()
RENDERER=()
SIZE="1600x900"
TARGET="high"
while [ $# -gt 0 ]; do
  case "$1" in
    --gpu-index) GPU=(--gpu-index "$2"); shift 2 ;;
    --size) SIZE="$2"; shift 2 ;;
    --target) TARGET="$2"; shift 2 ;;
    --renderer) RENDERER=(--rendering-method "$2"); shift 2 ;;
    *) DRIVE="$1"; shift ;;
  esac
done
GODOT="$(bash tools/godot.sh)" || exit 1
OUT="$(pwd)/out/capture/${DRIVE}"
rm -rf "${OUT}"
mkdir -p "${OUT}"
timeout 300 "${GODOT}" --path . --fixed-fps 60 "${GPU[@]}" "${RENDERER[@]}" --resolution "${SIZE}" -- \
  --drive="res://tools/drives/${DRIVE}.json" --out="${OUT}" --fps=60 2>&1 \
  | grep -E 'Vulkan|Using Device|drive|SCRIPT ERROR|Parse Error' || true
[ -f "${OUT}/report.json" ] || { echo "FAIL  no report.json in ${OUT}"; exit 1; }
python tools/contact_sheet.py "${OUT}" --target "${TARGET}"
