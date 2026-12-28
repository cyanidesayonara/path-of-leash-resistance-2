class_name HouseCorner
extends RefCounted
## A street corner of a building (world/house_mesh.gd): never a knife edge.
## The wall, its parapet and its stone courses go round it, and here and there
## it carries a round tower under a glazed dome, as the city's corners do.
## The tower stands out over the street from the first floor up, over any head.

const STEPS := 4  # faces round a corner
const TOWER := 1.75  # m, its radius
const TOWER_IN := 1.35  # m from both fronts to its middle
const TOWER_STEPS := 14
const CORBEL := 0.9  # m, the cone it grows out of
const OVER := 1.7  # m its wall stands over the roof
const RIM := 0.2  # m, the cornice under the dome
const DOME := Vector2(0.96, 1.25)  # its foot and its height, of the tower's radius
const DOME_RINGS := 5
const SPIKE := 1.1  # m

## Where the walls would meet (along the row, across it), and which way the
## building lies from there.
var at := Vector2.ZERO
var inward := Vector2.ONE


func _init(p_at: Vector2, p_inward: Vector2) -> void:
	at = p_at
	inward = p_inward


## The way `share` (0 to 1) round the corner faces.
func _out(share: float) -> Vector2:
	var a := share * PI * 0.5
	return Vector2(-inward.x * sin(a), -inward.y * cos(a))


static func _normal(m: HouseMesh, out: Vector2, up := 0.0) -> Vector3:
	return (m.p(out.x, up, out.y) - m.p(0.0, 0.0, 0.0)).normalized()


## A band round the corner `r` m from its middle between two heights.
func _band(m: HouseMesh, r: float, y0: float, y1: float, part: HouseMesh.Part, side := 1.0) -> void:
	var mid := at + inward * HouseMesh.ROUND
	for k in STEPS:
		var a := _out(float(k) / STEPS)
		var b := _out(float(k + 1) / STEPS)
		var pa := mid + a * r
		var pb := mid + b * r
		var na := _normal(m, a * side)
		var nb := _normal(m, b * side)
		m.bent(
			[m.p(pa.x, y0, pa.y), m.p(pb.x, y0, pb.y), m.p(pb.x, y1, pb.y), m.p(pa.x, y1, pa.y)],
			[na, nb, nb, na],
			part
		)


## The flat top or underside of a band, from `r0` out to `r1`.
func _lid(m: HouseMesh, r0: float, r1: float, y: float, part: HouseMesh.Part, up := 1.0) -> void:
	var mid := at + inward * HouseMesh.ROUND
	for k in STEPS:
		var a := _out(float(k) / STEPS)
		var b := _out(float(k + 1) / STEPS)
		var q: Array[Vector3] = []
		for one: Vector2 in [mid + a * r0, mid + b * r0, mid + b * r1, mid + a * r1]:
			q.append(m.p(one.x, y, one.y))
		m.quad(q, Vector3.UP * up, part)


static func wall(m: HouseMesh, c: HouseCorner, low: float, top: float) -> void:
	c._band(m, HouseMesh.ROUND, low, top, HouseMesh.Part.BLANK)


## A course of stone `out` m proud of the wall.
static func course(m: HouseMesh, c: HouseCorner, y0: float, y1: float, out: float) -> void:
	c._band(m, HouseMesh.ROUND + out, y0, y1, HouseMesh.Part.PALE)
	c._lid(m, HouseMesh.ROUND, HouseMesh.ROUND + out, y1, HouseMesh.Part.PALE)
	c._lid(m, HouseMesh.ROUND, HouseMesh.ROUND + out, y0, HouseMesh.Part.PALE, -1.0)


static func parapet(m: HouseMesh, c: HouseCorner, low: float, top: float) -> void:
	var r := HouseMesh.ROUND
	var inside := r - HouseMesh.THICK
	c._lid(m, 0.0, r, low, HouseMesh.Part.TERRACE)
	c._band(m, r, low, top, HouseMesh.Part.BLANK)
	c._band(m, inside, low, top, HouseMesh.Part.BLANK, -1.0)
	var lip := HouseMesh.COPING.y * 0.5
	var stone := HouseMesh.Part.PALE
	c._band(m, r + lip, top, top + HouseMesh.COPING.x * 0.8, stone)
	c._band(m, inside - lip, top, top + HouseMesh.COPING.x * 0.8, stone, -1.0)
	c._lid(m, inside - lip, r + lip, top + HouseMesh.COPING.x * 0.8, stone)


## A round tower from `low`, the first floor, to over the roof at `top`.
static func tower(m: HouseMesh, c: HouseCorner, low: float, top: float) -> void:
	var mid := c.at + c.inward * TOWER_IN
	var wall_top := top + OVER
	var stone := HouseMesh.Part.PALE
	var rings: Array[Vector2] = [
		Vector2(TOWER_IN - 0.25, low),
		Vector2(TOWER * 0.93, low + CORBEL * 0.55),
		Vector2(TOWER, low + CORBEL),
	]
	_turn(m, mid, rings, stone)
	_turn(m, mid, [Vector2(TOWER, low + CORBEL), Vector2(TOWER, wall_top)], HouseMesh.Part.TOWER)
	var out := TOWER + RIM
	_turn(
		m,
		mid,
		[
			Vector2(TOWER, wall_top - 0.3),
			Vector2(out, wall_top - 0.08),
			Vector2(out, wall_top + 0.1),
			Vector2(TOWER * DOME.x, wall_top + 0.16)
		],
		stone
	)
	var dome: Array[Vector2] = []
	for k in DOME_RINGS + 1:
		var a := PI * 0.5 * k / DOME_RINGS
		# a little pointed, as the glazed ones are
		var r := TOWER * DOME.x * pow(cos(a), 0.85) if k < DOME_RINGS else 0.05
		dome.append(Vector2(r, wall_top + 0.16 + TOWER * DOME.y * sin(a)))
	_turn(m, mid, dome, HouseMesh.Part.DOME)
	var tip := dome[-1].y
	_turn(m, mid, [Vector2(0.09, tip - 0.1), Vector2(0.02, tip + SPIKE)], HouseMesh.Part.DARK, 4)


## A surface turned round an upright axis at `mid`, through each (radius, y).
static func _turn(
	m: HouseMesh, mid: Vector2, rings: Array[Vector2], part: HouseMesh.Part, steps := TOWER_STEPS
) -> void:
	for j in rings.size() - 1:
		var lo := rings[j]
		var hi := rings[j + 1]
		var tilt := (lo.x - hi.x) / maxf(hi.y - lo.y, 0.001)
		for k in steps:
			var a := Vector2.from_angle(TAU * k / steps)
			var b := Vector2.from_angle(TAU * (k + 1) / steps)
			var q: Array[Vector3] = []
			for one: Vector3 in [
				Vector3(a.x * lo.x, lo.y, a.y * lo.x),
				Vector3(b.x * lo.x, lo.y, b.y * lo.x),
				Vector3(b.x * hi.x, hi.y, b.y * hi.x),
				Vector3(a.x * hi.x, hi.y, a.y * hi.x)
			]:
				q.append(m.p(mid.x + one.x, one.y, mid.y + one.z))
			var na := _normal(m, a, tilt)
			var nb := _normal(m, b, tilt)
			m.bent(q, [na, nb, nb, na], part, Vector2(k, k + 1) / float(steps))
