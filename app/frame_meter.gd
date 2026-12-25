class_name FrameMeter
extends RefCounted
## How smoothly a playtest's try ran (docs/specs/playtest.md): its frames
## counted by the millisecond, so a stutter shows beside the average.

const SLOWEST := 250  # ms, the last count holds everything slower
const SETTLE := 2.0  # s left out while the level loads its shaders
const SMOOTH := 34  # ms, under 30 frames a second from here on

var _counts := PackedInt32Array()
var _frames := 0
var _time := 0.0
var _wait := SETTLE


func _init() -> void:
	_counts.resize(SLOWEST + 1)


func frame(dt: float) -> void:
	if _wait > 0.0:
		_wait -= dt
		return
	_counts[clampi(roundi(dt * 1000.0), 0, SLOWEST)] += 1
	_frames += 1
	_time += dt


## Frames a second on average, the frame time 95 of 100 stay under, and the
## share of frames slower than 30 a second; empty before a second of play.
func report() -> Dictionary:
	if _time < 1.0:
		return {}
	var left := _frames * 0.95
	var p95 := 0
	while p95 < SLOWEST and left > _counts[p95]:
		left -= _counts[p95]
		p95 += 1
	var slow := 0
	for ms in range(SMOOTH, SLOWEST + 1):
		slow += _counts[ms]
	return {
		"fps": snappedf(_frames / _time, 0.1),
		"p95_ms": p95,
		"slow_percent": snappedf(100.0 * slow / _frames, 0.1),
		"seconds": snappedf(_time, 0.1),
	}
