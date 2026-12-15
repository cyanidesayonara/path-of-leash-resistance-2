#!/usr/bin/env bash
# Visible proof for a pull request: plays every drive in a project's
# tools/drives/ in proof mode (fast, no budget samples; app/drive.gd) and
# writes each drive's shots and report.json to <out>/<drive>/.
#   bash tools/proof.sh [--project DIR] [--out DIR] [--size WxH]
# --project defaults to this checkout; CI also runs it on the base commit
# so tools/contact_sheet.py --before can show before and after side by side.
# A drive that fails is reported and the others still run; the exit code
# is 1 when any failed: its folder has no report.json, or one of its
# expect steps failed (app/drive_expect.gd; the report says which).
set -uo pipefail
cd "$(dirname "$0")/.."
HERE="$(pwd)"
PROJECT="${HERE}"
OUT="${HERE}/out/proof/after"
SIZE="1280x720"
while [ $# -gt 0 ]; do
  case "$1" in
    --project) PROJECT="$(cd "$2" && pwd)"; shift 2 ;;
    --out) OUT="$2"; shift 2 ;;
    --size) SIZE="$2"; shift 2 ;;
    *) echo "unknown option $1"; exit 2 ;;
  esac
done
GODOT="$(bash tools/godot.sh)" || exit 1
case "${GODOT}" in /*|[A-Za-z]:*) ;; *) GODOT="${HERE}/${GODOT}" ;; esac
mkdir -p "${OUT}"
OUT="$(cd "${OUT}" && pwd)"  # Godot runs in --project: keep paths absolute
failed=0
for f in "${PROJECT}"/tools/drives/*.json; do
  [ -f "$f" ] || continue
  name="$(basename "$f" .json)"
  dest="${OUT}/${name}"
  rm -rf "${dest}"
  mkdir -p "${dest}"
  start=$(date +%s)
  timeout 900 "${GODOT}" --path "${PROJECT}" --fixed-fps 60 --resolution "${SIZE}" -- \
    --drive="res://tools/drives/${name}.json" --out="${dest}" --proof=1 --fps=60 > "${dest}/godot.log" 2>&1
  if [ -f "${dest}/report.json" ] && grep -qE '"failed": [1-9]' "${dest}/report.json"; then
    echo "FAIL  ${name}: an expect failed (log: ${dest}/godot.log)"
    grep "expect failed" "${dest}/godot.log"
    failed=1
  elif [ -f "${dest}/report.json" ]; then
    echo "ok    ${name} ($(( $(date +%s) - start )) s)"
  else
    echo "FAIL  ${name}: no report.json (log: ${dest}/godot.log)"
    tail -20 "${dest}/godot.log"
    failed=1
  fi
done
exit ${failed}
