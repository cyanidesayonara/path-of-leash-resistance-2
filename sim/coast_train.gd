class_name CoastTrain
extends RefCounted
## The coast line's train (docs/specs/badalona.md): it crosses the map on its
## bank, over the underpasses, by the tick alone, one way and then the other.
## Nobody can reach it, so it has no state and is in no hash.

const WEST := "train_west"
const EAST := "train_east"
const SPEED := 13.0  # m/s
const CARS := 4
const CAR := 11.0  # m from one car's middle to the next's
const LENGTH := CARS * CAR  # m
const PERIOD := 34.0  # s from one train to the next
const FIRST := 6.0  # s before the first
const OVER_RADIUS := 3.5  # m, a goal's default

var from := Vector3.ZERO
var to := Vector3.ZERO
var span := 0.0  # m


func _init(ends: Array[Vector3]) -> void:
	from = ends[0]
	to = ends[1]
	span = from.distance_to(to)


## The line's two ends, or nothing where a layout has none. Not a numbered
## route: nobody walks it, so no audit should either.
static func ends_of(layout: Layout) -> Array[Vector3]:
	var ends: Array[Vector3] = []
	if layout.anchors.has(WEST) and layout.anchors.has(EAST):
		ends = [layout.anchors[WEST], layout.anchors[EAST]]
	return ends


## Whether this one runs from `to` to `from`.
func back(tick: float) -> bool:
	return int(floorf(tick * SimClock.DT / PERIOD)) % 2 == 1


## Meters its nose has come along the line; past span + LENGTH it is gone,
## and below 0 it is not here yet.
func nose(tick: float) -> float:
	return (fposmod(tick * SimClock.DT, PERIOD) - FIRST) * SPEED


func here(tick: float) -> bool:
	var n := nose(tick)
	return n > 0.0 and n < span + LENGTH


## The middle of car `k` (0 leads), in meters along the line from `from`.
func car(k: int, tick: float) -> float:
	var s := nose(tick) - (float(k) + 0.5) * CAR
	return span - s if back(tick) else s


func point(s: float) -> Vector3:
	return from + (to - from) * (s / span)


## Whether some of it is over `p` now.
func over(p: Vector3, tick: float) -> bool:
	if not here(tick):
		return false
	var s := (p - from).dot(to - from) / span
	s = span - s if back(tick) else s
	return s <= nose(tick) and s >= nose(tick) - LENGTH
