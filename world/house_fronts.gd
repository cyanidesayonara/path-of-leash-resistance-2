class_name HouseFronts
extends RefCounted
## What the modernista houses of a street have that the others do not
## (docs/specs/barri-style.md, Houses): a wall that rises over the roof in a
## curve, a band of glazed tiles under it, a glazed bay out over the street, and
## in one town by the sea a ship on top. All in the house's own mesh.

const CUTS := 16  # pieces along a curve
const CAP := Vector2(0.13, 0.14)  # m up, and out past the wall
const FRIEZE := Vector2(0.62, 0.07)  # m up, m out
const FRIEZE_AT := 0.92  # m under the roof, to its middle
const PILASTER := Vector2(0.34, 0.1)  # m wide, m out
const BAY_OUT := 0.72  # m, a glazed bay
const BAY_WIDE := 0.94  # of a bay of the front
const BAY_FOOT := 0.34  # m, the slab it stands on
const BAY_ROOF := 0.2
const SHIP := Vector2(2.6, 2.2)  # m long and tall
const SHIP_T := 0.12
const ROUND := Vector2(1.62, 1.6)  # m, the dark round behind it: half as wide, and as tall
const BANDS := 14


## How high a crown stands over its foot, m, `t` from -1 to 1 along it.
static func height(shape: String, t: float) -> float:
	var a := absf(t)
	match shape:
		"arch":  # level shoulders, a round head between
			var u := a / 0.62
			return 0.22 + (1.05 * sqrt(1.0 - u * u) if u < 1.0 else 0.0)
		"bell":
			return 0.1 + 1.35 * pow(0.5 + 0.5 * cos(PI * a), 1.35)
		"wave":  # low, high, low
			return 0.45 + 0.3 * cos(TAU * 1.5 * t) + 0.35 * (1.0 - a)
		"steps":
			return 1.3 if a < 0.3 else (0.85 if a < 0.56 else (0.42 if a < 0.8 else 0.0))
		"ship":
			var v := a / 0.78
			return 0.3 + (1.9 * sqrt(1.0 - v * v) if v < 1.0 else 0.0)
	return 0.0


## The near or far front of one house, `d` across the row, up to `top`.
static func dress(
	m: HouseMesh, h: Houses, one: Houses.House, d: float, far: bool, top: float
) -> void:
	var out := 1.0 if far else -1.0
	var off := m.cut(far)
	var lo := one.lo + off.x
	var hi := one.hi - off.y
	var foot := m.foot()
	if Houses.PATTERNS[one.pattern] == "modernista":
		for a: float in [lo + PILASTER.x * 0.5, hi - PILASTER.x * 0.5]:
			var tall := top - foot - h.storey
			var size := Vector3(PILASTER.x, tall, PILASTER.y)
			m.box(a, foot + h.storey + tall * 0.5, d + out * PILASTER.y * 0.5, size, _stone())
	if Houses.roll([m.own()], 92) < one.kind.frieze:
		var band := Vector3(hi - lo - PILASTER.x * 2.0, FRIEZE.x, FRIEZE.y)
		var mid := (lo + hi) * 0.5
		var y := top - FRIEZE_AT
		m.box(mid, y, d + out * FRIEZE.y * 0.5, band, HouseMesh.Part.CERAMIC)
		for edge: float in [-0.5, 0.5]:
			var lip := Vector3(band.x, 0.07, FRIEZE.y + 0.05)
			m.box(mid, y + edge * FRIEZE.x, d + out * lip.z * 0.5, lip, _stone())
	var k := one.kind.bay_of(one.lo, one.hi, h.rhythm, m.own(), far)
	if k >= 0:
		var floors := roundi((top - foot) / h.storey)
		_bay(m, (k + 0.5) * h.rhythm, d, out, h, 2 if floors > 3 else 1)


static func _stone() -> HouseMesh.Part:
	return HouseMesh.Part.PALE


## A glazed bay over the door, `storeys` of the front tall, on a stepped foot.
static func _bay(m: HouseMesh, a: float, d: float, out: float, h: Houses, storeys: int) -> void:
	var wide := h.rhythm * BAY_WIDE
	var y0 := m.foot() + h.storey + BAY_FOOT * 0.4
	var y1 := y0 + storeys * h.storey - 0.35
	for step in 3:  # what carries it
		var share := 1.0 - 0.28 * step
		var size := Vector3(wide * (1.0 - 0.12 * step), BAY_FOOT / 3.0, BAY_OUT * share)
		m.box(a, y0 - BAY_FOOT / 3.0 * (step + 0.5), d + out * size.z * 0.5, size, _stone())
	var glass := Vector3(wide - 0.12, y1 - y0, BAY_OUT - 0.08)
	m.box(a, (y0 + y1) * 0.5, d + out * glass.z * 0.5, glass, HouseMesh.Part.GLAZED)
	var lid := Vector3(wide + 0.08, BAY_ROOF, BAY_OUT + 0.08)
	m.box(a, y1 + BAY_ROOF * 0.5, d + out * lid.z * 0.5, lid, _stone())


## What stands on a front's parapet, `y` up: a wall with a curved head and its
## stone cap.
static func crown(
	m: HouseMesh, name: String, one: Houses.House, d: float, far: bool, y: float
) -> void:
	var off := m.cut(far)
	var lo := one.lo + off.x
	var hi := one.hi - off.y
	var out := 1.0 if far else -1.0
	var half := minf((hi - lo) * 0.5, 4.2)
	var mid := (lo + hi) * 0.5
	var ts := PackedFloat64Array()
	for k in CUTS + 1:
		ts.append(k * 2.0 / CUTS - 1.0)
	if name == "steps":  # its corners are square
		ts = [-1.0, -0.8, -0.8, -0.56, -0.56, -0.3, -0.3, 0.3, 0.3, 0.56, 0.56, 0.8, 0.8, 1.0]
	for k in ts.size() - 1:
		var t0 := ts[k]
		var t1 := ts[k + 1]
		if t1 - t0 < 0.001:
			continue
		var inner := (t0 + t1) * 0.5
		var h0 := height(name, inner if name == "steps" else t0)
		var h1 := height(name, inner if name == "steps" else t1)
		_slice(m, mid + half * t0, mid + half * t1, y, Vector2(h0, h1), d, out)
	if name == "ship":
		_ship(m, mid, y + 0.35, d + out * SHIP_T * 0.5, out)
	elif name in ["arch", "bell", "steps"] and half > 2.0:
		var size := Vector3(half * 0.34, 0.42, 0.08)  # a tiled panel under its head
		m.box(mid, y + height(name, 0.0) * 0.42, d + out * 0.04, size, HouseMesh.Part.CERAMIC)


## One upright piece of a crown from `a0` to `a1`, its head running from one
## height to the other.
static func _slice(
	m: HouseMesh, a0: float, a1: float, y: float, h: Vector2, d: float, out: float
) -> void:
	if maxf(h.x, h.y) < 0.01:
		return
	var back := d - out * HouseMesh.THICK
	for face: Vector2 in [Vector2(d, out), Vector2(back, -out)]:
		var q: Array[Vector3] = [
			m.p(a0, y, face.x),
			m.p(a1, y, face.x),
			m.p(a1, y + h.y, face.x),
			m.p(a0, y + h.x, face.x)
		]
		m.quad(q, _way(m, Vector3(0.0, 0.0, face.y)), HouseMesh.Part.BLANK)
	for end: Vector2 in [Vector2(a0, -1.0), Vector2(a1, 1.0)]:  # seen where it steps
		var tall := h.x if end.y < 0.0 else h.y
		var side: Array[Vector3] = [
			m.p(end.x, y, d),
			m.p(end.x, y, back),
			m.p(end.x, y + tall, back),
			m.p(end.x, y + tall, d)
		]
		m.quad(side, _way(m, Vector3(end.y, 0.0, 0.0)), HouseMesh.Part.BLANK)
	# the cap: its face, its top and its underside
	var from := d + out * CAP.y
	var to := back - out * CAP.y * 0.5
	var rise := Vector3(h.x - h.y, a1 - a0, 0.0)
	var up := _way(m, rise)
	var lift := CAP.x
	var top: Array[Vector3] = [
		m.p(a0, y + h.x + lift, from),
		m.p(a1, y + h.y + lift, from),
		m.p(a1, y + h.y + lift, to),
		m.p(a0, y + h.x + lift, to)
	]
	m.quad(top, up, _stone())
	var ahead: Array[Vector3] = [m.p(a0, y + h.x, from), m.p(a1, y + h.y, from), top[1], top[0]]
	m.quad(ahead, _way(m, Vector3(0.0, 0.0, out)), _stone())
	var under: Array[Vector3] = [ahead[0], ahead[1], m.p(a1, y + h.y, d), m.p(a0, y + h.x, d)]
	m.quad(under, -up, _stone())


static func _way(m: HouseMesh, v: Vector3) -> Vector3:
	return (m.p(v.x, v.y, v.z) - m.p(0.0, 0.0, 0.0)).normalized()


## A sailing boat in relief: hull, mast and two sails, on a tiled sea.
static func _ship(m: HouseMesh, a: float, y: float, d: float, out: float) -> void:
	var half := SHIP.x * 0.5
	var sea := Vector3(SHIP.x * 1.25, 0.2, 0.1)
	m.box(a, y - 0.02, d, sea, HouseMesh.Part.CERAMIC)
	for k in BANDS:  # a dark round behind it
		var up := (k + 0.5) / BANDS
		var size := Vector3(ROUND.x * 2.0 * sqrt(1.0 - up * up), ROUND.y / BANDS, 0.05)
		m.box(a, y + 0.08 + ROUND.y * up, d - out * 0.03, size, HouseMesh.Part.DARK)
	var face := d + out * SHIP_T * 0.5
	var shapes := {
		HouseMesh.Part.PALE:
		[
			[
				Vector2(-half, 0.5),
				Vector2(half * 1.08, 0.56),
				Vector2(half * 0.74, 0.1),
				Vector2(-half * 0.78, 0.1)
			],
			[Vector2(-0.04, 0.5), Vector2(0.04, 0.5), Vector2(0.03, 1.72), Vector2(-0.03, 1.72)],
			[
				Vector2(0.08, 0.68),
				Vector2(half * 0.94, 0.72),
				Vector2(0.5, 1.2),
				Vector2(0.08, 1.66)
			],
			[
				Vector2(-0.08, 0.68),
				Vector2(-half * 0.86, 0.68),
				Vector2(-0.55, 1.12),
				Vector2(-0.08, 1.6)
			],
		],
	}
	for part: HouseMesh.Part in shapes:
		for shape: Array in shapes[part]:
			var q: Array[Vector3] = []
			for v: Vector2 in shape:
				q.append(m.p(a + v.x, y + v.y, face))
			m.quad(q, _way(m, Vector3(0.0, 0.0, out)), part)
