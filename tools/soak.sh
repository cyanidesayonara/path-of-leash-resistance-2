#!/usr/bin/env bash
# The long soak (docs/specs/soak.md): seeded random play on every layout,
# one and two pairs, every invariant checked every tick.
#   bash tools/soak.sh [seeds=50] [seconds=120] [jobs=4]
# Splits the seeds over `jobs` headless Godot processes. Writes each job's
# log and the replay of every breach to out/soak/; play one back with
#   godot --path . -- --layout=res://data/layouts/<layout>.json --replay=<file>
# Exit code 1 on any breach. Weekly in CI (.github/workflows/ci.yml, soak).
set -uo pipefail
cd "$(dirname "$0")/.."
SEEDS="${1:-50}"
SECONDS_EACH="${2:-120}"
JOBS="${3:-4}"
(( JOBS >= 1 )) || JOBS=1
GODOT="$(bash tools/godot.sh)" || exit 1
out="$(pwd)/out/soak"
rm -rf "${out}"
mkdir -p "${out}"
# a stale class cache fails every job: always import first
timeout 300 "${GODOT}" --headless --path . --import >/dev/null 2>&1

per=$(( (SEEDS + JOBS - 1) / JOBS ))
pids=()
for (( j = 0; j < JOBS; j++ )); do
  from=$(( j * per + 1 ))
  to=$(( (j + 1) * per ))
  (( to > SEEDS )) && to=${SEEDS}
  (( from > to )) && break
  # under the CI job's 60 minutes, so a hang still uploads the replays
  timeout 2700 "${GODOT}" --headless --path . -s tools/soak.gd -- \
    --from="${from}" --to="${to}" --seconds="${SECONDS_EACH}" --out="${out}" \
    > "${out}/job${j}.log" 2>&1 &
  pids+=($!)
done
status=0
for p in "${pids[@]}"; do
  wait "${p}" || status=1
done
# job order keeps each breach next to its replay line
cat "${out}"/job*.log | grep -E '^soak |^BREACH|^  replay:' > "${out}/summary.txt"
if grep -qE 'SCRIPT ERROR|Parse Error|Failed to load script' "${out}"/job*.log; then
  grep -hE 'SCRIPT ERROR|Parse Error|Failed to load script' "${out}"/job*.log | sort | uniq -c
  status=1
fi
grep -E '^BREACH|^  replay:' "${out}/summary.txt"
echo "$(grep -c '^soak ' "${out}/summary.txt") runs, $(grep -c '^BREACH' "${out}/summary.txt") breaches (${out}/summary.txt)"
[ "${status}" -eq 0 ] && echo "SOAK OK" || echo "SOAK FAILED"
exit "${status}"
