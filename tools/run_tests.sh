#!/usr/bin/env bash
# Runs everything a change must pass, the way CI runs it:
#   bash tools/run_tests.sh [FILTER]          the full tier, before a commit
#   bash tools/run_tests.sh --fast [FILTER]   the fast tier, after every edit
#   bash tools/run_tests.sh --share=bouts     the full tier's boss fights only,
#   bash tools/run_tests.sh --share=tools     its checks and Python tool tests,
#   bash tools/run_tests.sh --share=game      and all the rest: CI's three jobs
# 1. static checks (tools/check.py), 2. Python tool tests, 3. the GDScript
# tests, 4. smoke runs. Any SCRIPT ERROR or Parse Error in Godot's output
# fails the run even if every check passed: a runtime error in code a test
# merely calls is only logged (PoLR 1 lesson, #32).
# The fast tier runs 1-3 side by side without the tests marked full
# (`const TIER := "full"` in a GDScript file, @full_tier in Python) and
# without the smoke runs, in under FAST_BUDGET seconds. The full tier runs the
# tool tests beside the boss fights, then the other GDScript files in several
# Godot processes, then what is timed (the rope budget) alone.
set -uo pipefail
cd "$(dirname "$0")/.."
FAST_BUDGET=30
SLOW_PARTS=12  # the heaviest takes 120 s on a good machine, and CI has some at half speed
FAST_PARTS=4  # small enough that a slow machine of CI's is inside the limit too
USAGE="run_tests.sh [--fast | --share=bouts|tools|game] [FILTER]"
FAST=0
SHARE=""
FILTER=""
for arg in "$@"; do
  case "${arg}" in
    --fast) FAST=1 ;;
    --share=bouts|--share=tools|--share=game) SHARE="${arg#--share=}" ;;
    -*) echo "unknown option ${arg} (${USAGE})"; exit 2 ;;
    *) [ -z "${FILTER}" ] || { echo "one FILTER only (${USAGE})"; exit 2; }; FILTER="${arg}" ;;
  esac
done
GODOT="$(bash tools/godot.sh)" || exit 1
export GODOT  # tests/tools/test_drive_repeat.py plays a drive
status=0

# the class cache (class_name) must exist before scripts load headless
[ -f .godot/global_script_class_cache.cfg ] || "${GODOT}" --headless --path . --import >/dev/null 2>&1

# Fails on script errors in a Godot log even when its tests passed.
script_errors() {
  if grep -qE 'SCRIPT ERROR|Parse Error|Failed to load script' "$1"; then
    echo "FAIL  script errors in Godot output:"
    grep -E 'SCRIPT ERROR|Parse Error|Failed to load script' "$1" | sort | uniq -c
    return 1
  fi
}

# Names a Godot test process that failed by its exit code: a timeout or a
# crash prints no FAIL line of its own.
godot_failed() {
  local why="exit $2"
  [ "$2" -eq 124 ] && why="timed out after $3 s"
  echo "FAIL  GDScript tests, tier $1 (${why})"
}

if [ "${FAST}" -eq 1 ]; then
  start=${SECONDS}
  d="$(mktemp -d)"
  p_check="" p_py="" p_gd=""
  # background jobs ignore Ctrl-C without job control: stop them with the run
  trap 'kill ${p_check} ${p_py} ${p_gd} 2>/dev/null; rm -rf "${d}"' EXIT
  trap 'exit 130' INT TERM
  python tools/check.py > "${d}/check" 2>&1 &
  p_check=$!
  POLR2_TIER=fast python -m unittest discover -s tests/tools -q > "${d}/py" 2>&1 &
  p_py=$!
  timeout 300 "${GODOT}" --headless --path . -s tools/run_tests.gd -- --tier=fast ${FILTER:+--filter=$FILTER} > "${d}/gd" 2>&1 &
  p_gd=$!
  wait "${p_check}" || status=1
  cat "${d}/check"
  if wait "${p_py}"; then tail -3 "${d}/py"; else cat "${d}/py"; status=1; fi
  wait "${p_gd}"
  rc_gd=$?
  grep -vE '^Godot Engine|^$' "${d}/gd"
  [ "${rc_gd}" -eq 0 ] || { godot_failed fast "${rc_gd}" 300; status=1; }
  script_errors "${d}/gd" || status=1
  took=$((SECONDS - start))
  if [ "${took}" -gt "${FAST_BUDGET}" ]; then
    echo "slow  the fast tier took ${took} s (budget ${FAST_BUDGET} s, a warning): the slow lines above say what to move"
  else
    echo "ok    fast tier in ${took} s (budget ${FAST_BUDGET} s)"
  fi
  [ "${status}" -eq 0 ] && echo "FAST OK (the full tier runs before a commit)" || echo "FAILED"
  exit "${status}"
fi

case "${SHARE}" in ""|tools) python tools/check.py || status=1 ;; esac
# the tool tests, beside the boss fights below. Their last lines when green;
# every line when not, so CI's log names the test
py_log="$(mktemp)"
p_py=""
tool_tests_done() {
  [ -n "${p_py}" ] || return 0
  if wait "${p_py}"; then tail -3 "${py_log}"; else cat "${py_log}"; status=1; fi
  p_py=""
}
# POLR2_TIER=full: an exported fast would skip the @full_tier tests here
case "${SHARE}" in ""|tools)
  POLR2_TIER=full python -m unittest discover -s tests/tools -q > "${py_log}" 2>&1 &
  p_py=$!
esac
if [ "${SHARE}" = tools ]; then
  tool_tests_done
  rm -f "${py_log}"
  [ "${status}" -eq 0 ] && echo "TOOLS OK (--share=bouts and --share=game run the others)" || echo "FAILED"
  exit "${status}"
fi

log="$(mktemp)"
rc=0
# boss fights played whole (`const TIER := "bouts"`): long but not timed, so
# each file has a process of its own, side by side, before anything timed; as
# many at once as there are cores, or each is slowed past its limit
bouts_dir="$(mktemp -d)"
cores="$(nproc 2>/dev/null || echo 4)"
bouts=()
for f in $(grep -l '^const TIER := "bouts"' tests/*/test_*.gd); do
  [ "${SHARE}" != game ] || break
  name="$(basename "${f}" .gd)"
  [ -z "${FILTER}" ] || [[ "res://${f}" == *"${FILTER}"* ]] || continue
  while [ "$(jobs -rp | wc -l)" -ge "${cores}" ]; do sleep 0.5; done
  timeout 300 "${GODOT}" --headless --path . -s tools/run_tests.gd -- --tier=bouts --filter="${name}.gd" > "${bouts_dir}/${name}" 2>&1 &
  bouts+=("${name}:$!")
done
for b in ${bouts[@]+"${bouts[@]}"}; do
  wait "${b#*:}"
  rc_b=$?
  echo "${b%%:*}: $(grep -vE '^Godot Engine|^$' "${bouts_dir}/${b%%:*}")"
  [ "${rc_b}" -eq 0 ] || { godot_failed "bouts, ${b%%:*}" "${rc_b}" 300; rc=1; }
  script_errors "${bouts_dir}/${b%%:*}" || rc=1
done
rm -rf "${bouts_dir}"
if [ "${SHARE}" = bouts ]; then
  rm -f "${py_log}" "${log}"
  [ "${rc}" -eq 0 ] && echo "BOUTS OK (--share=tools and --share=game run the others)" || echo "FAILED"
  exit "${rc}"
fi
tool_tests_done
# the fast-tier files beside the full-tier ones (goldens, replays, soak),
# dealt over FAST_PARTS and SLOW_PARTS processes, no more at once than there
# are cores; each has its own timeout
parts_dir="$(mktemp -d)"
runs=()
for k in $(seq "${FAST_PARTS}"); do runs+=("fast:${k}/${FAST_PARTS}"); done
for k in $(seq "${SLOW_PARTS}"); do runs+=("slow:${k}/${SLOW_PARTS}"); done
pids=()
for r in "${runs[@]}"; do
  while [ "$(jobs -rp | wc -l)" -ge "${cores}" ]; do sleep 0.5; done
  timeout 300 "${GODOT}" --headless --path . -s tools/run_tests.gd -- --tier="${r%%:*}" --part="${r#*:}" ${FILTER:+--filter=$FILTER} > "${parts_dir}/${r//[:\/]/_}" 2>&1 &
  pids+=("$!")
done
for i in "${!runs[@]}"; do
  wait "${pids[${i}]}"
  rc_t=$?
  out="${parts_dir}/${runs[${i}]//[:\/]/_}"
  echo "${runs[${i}]}: $(grep -vE '^Godot Engine|^$|^slow  ' "${out}")"
  [ "${rc_t}" -eq 0 ] || { godot_failed "${runs[${i}]}" "${rc_t}" 300; rc=1; }
  script_errors "${out}" || rc=1
done
rm -rf "${parts_dir}"
rm -f "${py_log}"
# what is measured (`const TIER := "timed"`) has the machine to itself
timeout 120 "${GODOT}" --headless --path . -s tools/run_tests.gd -- --tier=timed ${FILTER:+--filter=$FILTER} 2>&1 | tee "${log}" | grep -vE '^Godot Engine|^$'
rc_t=${PIPESTATUS[0]}
[ "${rc_t}" -eq 0 ] || { godot_failed timed "${rc_t}" 120; rc=1; }
script_errors "${log}" || rc=1
# 4. smoke: the game boots headless, plays, saves its replay, and that
# replay loads and plays back.
if [ -z "${FILTER}" ]; then
  timeout 120 "${GODOT}" --headless --path . --quit-after 240 > "${log}" 2>&1
  timeout 120 "${GODOT}" --headless --path . --quit-after 240 -- --replay=user://replays/last.plr2 >> "${log}" 2>&1
  drive_out="$(pwd)/out/drive_smoke"
  rm -rf "${drive_out}"
  timeout 120 "${GODOT}" --headless --path . -- --drive=res://tools/drives/test_street.json --out="${drive_out}" >> "${log}" 2>&1
  python -c "import json,sys; r=json.load(open(sys.argv[1])); sys.exit(0 if len(r['states'])==4 and len(r['budgets'])==3 else 1)" "${drive_out}/report.json" || echo "drive report incomplete" >> "${log}"
  # a feel card played in the game by real key events (docs/specs/playtest.md)
  keys_out="$(pwd)/out/playtest_keys"
  mkdir -p "${keys_out}"
  timeout 120 "${GODOT}" --headless --path . -s tools/playtest_keys.gd -- "${keys_out}" > "${keys_out}/godot.log" 2>&1
  # the boot paths tools/play.py uses: asking the build, and a card from a file
  # a saved mute holds from a level's first frame (Santtu, 2026-12-14: N, then
  # a level still played sound for a moment as it started)
  printf '{"version": 2, "muted": true}' > "${keys_out}/muted_save.json"
  timeout 60 "${GODOT}" --headless --path . --quit-after 30 -- --save="${keys_out}/muted_save.json" --layout=res://data/layouts/test_street.json > "${keys_out}/mute.log" 2>&1
  grep -q '^audio: muted from the first frame (music began muted)' "${keys_out}/mute.log" || echo "mute leaked: the music began before the saved mute" >> "${log}"
  timeout 60 "${GODOT}" --headless --path . --quit-after 60 -- --capabilities="${keys_out}/capabilities.json" >> "${log}" 2>&1
  grep -q '"playtest":1' "${keys_out}/capabilities.json" 2>/dev/null || echo "playtest keys failed: no capabilities" >> "${log}"
  printf '{"title": "smoke", "build": "source", "items": [{"do": "a", "options": ["--players=2"]}]}' > "${keys_out}/card.json"
  timeout 60 "${GODOT}" --headless --path . --quit-after 120 -- --playtest="${keys_out}/card.json" --playtest-out="${keys_out}" >> "${log}" 2>&1
  if grep -q '^ok    playtest keys' "${keys_out}/godot.log"; then
    grep '^ok    playtest keys' "${keys_out}/godot.log"
  else
    echo "playtest keys failed" >> "${log}"
    grep -E '^FAIL|SCRIPT ERROR' "${keys_out}/godot.log" >> "${log}"
  fi
  if grep -qE 'SCRIPT ERROR|Parse Error|Failed to load script|not a replay|drifted|drive report incomplete|playtest keys failed|mute leaked|^playtest: ' "${log}" || ! grep -q '^replay: ' "${log}"; then
    echo "FAIL  smoke run:"
    grep -vE '^Godot Engine|^$' "${log}" | head -20
    rc=1
  else
    echo "ok    smoke run (boot, record, replay, drive)"
  fi
fi
rm -f "${log}"
[ "${rc}" -eq 0 ] || status=1
done_as="ALL OK"
[ -z "${SHARE}" ] || done_as="GAME OK (--share=bouts and --share=tools run the others)"
[ "${status}" -eq 0 ] && echo "${done_as}" || echo "FAILED"
exit "${status}"
