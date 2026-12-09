#!/usr/bin/env bash
# Runs everything a change must pass, the way CI runs it:
#   bash tools/run_tests.sh [FILTER]
# 1. static checks (tools/check.py), 2. Python tool tests, 3. the GDScript
# tests in one headless Godot process. Any SCRIPT ERROR or Parse Error in
# Godot's output fails the run even if every check passed: a runtime error in
# code a test merely calls is only logged (PoLR 1 lesson, #32).
set -uo pipefail
cd "$(dirname "$0")/.."
FILTER="${1:-}"
GODOT="$(bash tools/godot.sh)" || exit 1
export GODOT  # tests/tools/test_drive_repeat.py plays a drive
status=0

python tools/check.py || status=1
# the last lines when green; every line when not, so CI's log names the test
py_log="$(mktemp)"
if python -m unittest discover -s tests/tools -q > "${py_log}" 2>&1; then
  tail -3 "${py_log}"
else
  cat "${py_log}"
  status=1
fi
rm -f "${py_log}"

# the class cache (class_name) must exist before scripts load headless
[ -f .godot/global_script_class_cache.cfg ] || "${GODOT}" --headless --path . --import >/dev/null 2>&1

log="$(mktemp)"
timeout 600 "${GODOT}" --headless --path . -s tools/run_tests.gd -- ${FILTER:+--filter=$FILTER} 2>&1 | tee "${log}" | grep -vE '^Godot Engine|^$'
rc=${PIPESTATUS[0]}
if grep -qE 'SCRIPT ERROR|Parse Error|Failed to load script' "${log}"; then
  echo "FAIL  script errors in Godot output:"
  grep -E 'SCRIPT ERROR|Parse Error|Failed to load script' "${log}" | sort | uniq -c
  rc=1
fi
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
  if grep -qE 'SCRIPT ERROR|Parse Error|Failed to load script|not a replay|drifted|drive report incomplete|playtest keys failed|^playtest: ' "${log}" || ! grep -q '^replay: ' "${log}"; then
    echo "FAIL  smoke run:"
    grep -vE '^Godot Engine|^$' "${log}" | head -20
    rc=1
  else
    echo "ok    smoke run (boot, record, replay, drive)"
  fi
fi
rm -f "${log}"
[ "${rc}" -eq 0 ] || status=1
[ "${status}" -eq 0 ] && echo "ALL OK" || echo "FAILED"
exit "${status}"
