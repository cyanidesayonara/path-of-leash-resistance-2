#!/usr/bin/env bash
# Visible proof for a pull request: plays every drive in a project's
# tools/drives/ in proof mode (fast, no budget samples; app/drive.gd) and
# writes each drive's shots and report.json to <out>/<drive>/.
#   bash tools/proof.sh [--project DIR] [--out DIR] [--size WxH] [--jobs N] [--since SHA]
# --since plays the drives changed since SHA first (tools/proof_order.py).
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
JOBS=1  # drives side by side
SINCE=""
while [ $# -gt 0 ]; do
  case "$1" in
    --project) PROJECT="$(cd "$2" && pwd)"; shift 2 ;;
    --out) OUT="$2"; shift 2 ;;
    --size) SIZE="$2"; shift 2 ;;
    --jobs) JOBS="$2"; shift 2 ;;
    --since) SINCE="$2"; shift 2 ;;
    *) echo "unknown option $1"; exit 2 ;;
  esac
done
GODOT="$(bash tools/godot.sh)" || exit 1
case "${GODOT}" in /*|[A-Za-z]:*) ;; *) GODOT="${HERE}/${GODOT}" ;; esac
mkdir -p "${OUT}"
OUT="$(cd "${OUT}" && pwd)"  # Godot runs in --project: keep paths absolute

# One drive, whole in its own folder and process; its line is one write, so
# two side by side do not mix.
play() {
  local name dest start said
  name="$(basename "$1" .json)"
  dest="${OUT}/${name}"
  rm -rf "${dest}"
  mkdir -p "${dest}"
  start=$(date +%s)
  timeout 900 "${GODOT}" --path "${PROJECT}" --fixed-fps 60 --resolution "${SIZE}" -- \
    --drive="res://tools/drives/${name}.json" --out="${dest}" --proof=1 --fps=60 > "${dest}/godot.log" 2>&1
  if [ -f "${dest}/report.json" ] && grep -qE '"failed": [1-9]' "${dest}/report.json"; then
    said="$(grep "expect failed" "${dest}/godot.log")"
    printf 'FAIL  %s: an expect failed (log: %s)\n%s\n' "${name}" "${dest}/godot.log" "${said}"
    return 1
  elif grep -qE 'SCRIPT ERROR|Parse Error' "${dest}/godot.log"; then
    said="$(grep -A1 -E 'SCRIPT ERROR|Parse Error' "${dest}/godot.log" | sort | uniq -c | sort -rn | head -6)"
    printf 'FAIL  %s: script errors (log: %s)\n%s\n' "${name}" "${dest}/godot.log" "${said}"
    return 1
  elif [ -f "${dest}/report.json" ]; then
    echo "ok    ${name} ($(( $(date +%s) - start )) s)"
  else
    said="$(tail -20 "${dest}/godot.log")"
    printf 'FAIL  %s: no report.json (log: %s)\n%s\n' "${name}" "${dest}/godot.log" "${said}"
    return 1
  fi
}
export -f play
export OUT PROJECT SIZE GODOT
shopt -s nullglob
drives=("${PROJECT}"/tools/drives/*.json)
[ ${#drives[@]} -eq 0 ] && exit 0
if [ -n "${SINCE}" ]; then  # without an order, the alphabet's
  names=()
  for d in "${drives[@]}"; do names+=("$(basename "${d}" .json)"); done
  mapfile -t names < <(python "${HERE}/tools/proof_order.py" --since "${SINCE}" "${names[@]}" | tr -d '\r')
  [ ${#names[@]} -eq ${#drives[@]} ] && drives=("${names[@]/%/.json}")
fi
# xargs is 123 when any of them failed
printf '%s\0' "${drives[@]}" | xargs -0 -P "${JOBS}" -I{} bash -c 'play "$1"' _ {} || exit 1
