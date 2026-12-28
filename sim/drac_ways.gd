class_name DracWays
extends RefCounted
## The two ways El Drac knows by heart (DracSim): up his column, and home.

const HUG_R := 0.82  # m from the middle of his column
const HUG_LOW := 1.25  # m, his tail, and his shoulders over it
const HUG_RISE := 0.95
const HUG_TURNS := 1.0
const PLINTH := 0.82  # m, the top of it
## Home from his column: meters out and up, over the railing and the water.
const OVER: Array[Vector2] = [
	Vector2(2.6, 0.0),
	Vector2(6.6, 0.0),
	Vector2(7.6, 0.75),
	Vector2(8.2, 0.75),
	Vector2(9.2, -0.4),
	Vector2(13.2, -0.2),
]


## Once round his column, going up.
static func up(column: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for k in 33:
		var u := k / 32.0
		var a := PI * 0.5 - TAU * HUG_TURNS * u
		var rise := HUG_LOW * smoothstep(0.0, 0.12, u) + HUG_RISE * u
		out.append(column + Vector3(SimMath.cos(a) * HUG_R, rise, SimMath.sin(a) * HUG_R))
	# and on, until the last of his tail is up as well
	for k in range(1, 9):
		var a := PI * 0.5 - TAU * (HUG_TURNS + k * 0.03)
		out.append(
			column + Vector3(SimMath.cos(a) * HUG_R, HUG_LOW + HUG_RISE, SimMath.sin(a) * HUG_R)
		)
	return out


## Over the railing, down past his water and onto the plinth.
static func home(column: Vector3, plinth: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in OVER:
		out.append(column + Vector3(0.0, p.y, p.x))
	out.append(plinth + Vector3(0.0, PLINTH, 0.4))
	return out
