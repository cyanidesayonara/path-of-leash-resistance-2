class_name StairEase
extends RefCounted
## A body going up or down a stair, drawn climbing it: the sim puts its feet
## on the next tread in one tick, and the view takes a moment over it
## (docs/specs/santa-coloma.md). One for each body drawn.

const LEAST := 0.04  # m, less than this between two draws is no stair
const MOST := 0.6  # m, more is a teleport
const HALF_LIFE := 0.045  # s

var under := 0.0  # m the body is drawn below (or above) where it stands
var _y := INF


## Where to draw a body that stands at `at`.
func ease_in(at: Vector3, dt: float, flying := false) -> Vector3:
	var step := at.y - _y if _y < INF else 0.0
	_y = at.y
	if flying or absf(step) > MOST:
		under = 0.0
		return at
	if absf(step) > LEAST:
		under = clampf(under + step, -MOST, MOST)
	under *= pow(0.5, dt / HALF_LIFE)
	return at + Vector3.DOWN * under
