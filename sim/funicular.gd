class_name Funicular
extends RefCounted
## The funicular beside a walk (docs/specs/tibidabo.md): up out of the woods,
## over the edge, along its anchors to the top station, a stop, and back
## down. Where the carriage is follows from the tick alone, so there is no
## state to hash and what is drawn and what a goal reads never differ. It runs
## behind a fence and touches nobody.

const ANCHORS := "funicular"
const RUN := 15.0  # s, from one end to the other
const WAIT := 5.0  # s at each end
const PERIOD := 2.0 * (RUN + WAIT)
const BELOW := 60.0  # m of track down the slope before the first anchor
const EASE_OVER := 20.0  # m over which the ground tips over the edge
const GRADE := 0.5  # how steep the slope is past that
const WATCH_RADIUS := 9.0  # m from the carriage, for the goal

var length := 0.0  # m, the whole track
var _stops: Array[Vector3] = []


func _init(stops: Array[Vector3]) -> void:
	_stops = stops
	length = BELOW
	for i in stops.size() - 1:
		length += _flat(stops[i], stops[i + 1])


## The track's anchors, bottom to top; empty for a layout without one.
static func stops_of(layout: Layout) -> Array[Vector3]:
	var none: Array[Vector3] = []
	if layout.anchor_kinds.get(ANCHORS + "_0", "") != ANCHORS:
		return none
	var out := layout.route(ANCHORS)
	return out if out.size() >= 2 else none


## How far the hillside has fallen `past` metres beyond the edge.
static func drop(past: float) -> float:
	if past <= 0.0:
		return 0.0
	if past < EASE_OVER:
		return past * past * GRADE * 0.5 / EASE_OVER
	return (past - EASE_OVER * 0.5) * GRADE


## The track `at` metres from its lower end.
func point(at: float) -> Vector3:
	var first := _stops[0]
	var on := at - BELOW
	if on <= 0.0:
		var down := first - _stops[1]
		var n := Vector3(down.x, 0.0, down.z).normalized()
		return first + n * -on + Vector3.DOWN * drop(-on)
	for i in _stops.size() - 1:
		var leg := _flat(_stops[i], _stops[i + 1])
		if on <= leg:
			return _stops[i].lerp(_stops[i + 1], on / leg)
		on -= leg
	return _stops[-1]


## How far along the carriage is `ticks` after the walk began: 0 is down in
## the woods. A fraction of a tick is a frame between two.
func along(ticks: float) -> float:
	var t := fposmod(ticks * SimClock.DT, PERIOD)
	if t < RUN:
		return length * _ease(t / RUN)
	if t < RUN + WAIT:
		return length
	if t < RUN * 2.0 + WAIT:
		return length * (1.0 - _ease((t - RUN - WAIT) / RUN))
	return 0.0


func moving(ticks: float) -> bool:
	return fposmod(ticks * SimClock.DT, RUN + WAIT) < RUN


## The carriage goes by within `radius` of `p`, up on the level.
func passes(p: Vector3, radius: float, tick: int) -> bool:
	if not moving(tick):
		return false
	var on := along(tick)
	return on > BELOW and _flat(point(on), p) <= radius


static func _ease(f: float) -> float:
	return f * f * (3.0 - 2.0 * f)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
