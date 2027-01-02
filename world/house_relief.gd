class_name HouseRelief
extends RefCounted
## What stands proud of a house's front (docs/specs/barri-style.md, Houses):
## hoods over its windows, a course over the shops, a drainpipe, awnings and
## signs, and what crowns it. All in the house's own mesh, so a street of it
## costs no more to draw. The openings' own depth is the shader's.

enum Crown { PLAIN, EAVE, GABLE, POSTS }

const HOOD := Vector3(0.62, 0.1, 0.17)  # share of a bay, m up, m out
const HOOD_AT := 0.9  # of a storey
const PIPE := 0.11  # m
const COURSE := Vector2(0.14, 0.13)  # m up, m out
const AWNING := 0.86  # share of a bay
const AWNING_FROM := 2.5  # m over the pavement, at the wall
const AWNING_TO := 2.24
const URN := Vector3(0.34, 0.44, 0.34)
const AWNING_OUT := 0.95
const VALANCE := 0.2
## A trade's sign on its bracket, under the course over the shops.
const SIGN := Vector3(0.07, 0.52, 0.52)  # m thick, tall and out
const SIGN_OFF := 0.2  # m from the wall
const ARM := 0.045  # m thick
const ARM_UNDER := 0.07  # m, the arm below the course
const EAVE := 0.42  # m, an overhanging cornice
const GABLE := 5  # steps of a round gable
const POSTS := 0.42  # m from one baluster to the next
const HOODED := ["balconies", "eixample"]


static func crown_of(one: Houses.House, own: float) -> Crown:
	if one.roof == "tiled" or one.roof == "battlements" or one.landmark:
		return Crown.PLAIN
	var r := Houses.roll([own], 31)
	if r < 0.36:
		return Crown.EAVE
	if r < 0.54 and one.hi - one.lo < 11.0:
		return Crown.GABLE
	return Crown.POSTS if r < 0.74 else Crown.PLAIN


## The near or far front of one house, `d` across the row, up to `top`.
static func front(
	m: HouseMesh, h: Houses, one: Houses.House, d: float, far: bool, top: float, shops: bool
) -> void:
	var foot := m.foot()
	if one.landmark or top - foot < h.storey * 0.9:
		return  # none of its own, or no front on this side
	var own := m.own()
	var out := 1.0 if far else -1.0
	var off := m.cut(far)
	var wide := one.hi - one.lo - off.x - off.y
	var mid := (one.lo + off.x + one.hi - off.y) * 0.5
	var bay := h.rhythm
	var floors := roundi((top - foot) / h.storey)
	m.box(
		mid,
		foot + h.storey - COURSE.x,
		d + out * COURSE.y * 0.5,
		Vector3(wide, COURSE.x, COURSE.y),
		HouseMesh.Part.PALE
	)
	var y1 := foot + h.storey - COURSE.x * 0.5
	for c in _corners(m, one, d, far):
		HouseCorner.course(m, c, y1 - COURSE.x, y1, COURSE.y)
	if Houses.roll([own], 32) < 0.6:
		var low_end := Houses.roll([own], 33) < 0.5
		var pipe := one.lo + off.x + PIPE if low_end else one.hi - off.y - PIPE
		var tall := top - foot - 0.4
		m.box(
			pipe,
			foot + 0.4 + tall * 0.5,
			d + out * PIPE * 0.6,
			Vector3(PIPE, tall, PIPE),
			HouseMesh.Part.DARK
		)
	var hooded := one.kind.pattern in HOODED and Houses.roll([own], 34) < 0.75
	for k in range(ceili((one.lo - 0.01) / bay), floori((one.hi + 0.01) / bay)):
		var a := (k + 0.5) * bay
		for flr in range(1, floors if hooded else 1):
			var y := foot + (flr + HOOD_AT) * h.storey
			var size := Vector3(HOOD.x * bay, HOOD.y, HOOD.z)
			m.box(a, y, d + out * HOOD.z * 0.5, size, HouseMesh.Part.PALE)
		if shops:
			_shop(m, h, one, k, far, d)
	HouseFronts.dress(m, h, one, d, far, top)
	var crowns := one.kind.crowns
	if crowns.is_empty() or one.roof == "tiled":
		_crown(m, one, d, far, top, crown_of(one, own))
		return
	var name := crowns[int(Houses.roll([own], 35) * crowns.size()) % crowns.size()]
	var known := HouseKind.CROWNS.find(name)  # the first of them are the ones below
	if known < Crown.size():
		var here: Crown = Crown.values()[known]
		_crown(m, one, d, far, top, here)
	else:
		HouseFronts.crown(m, name, one, d, far, top + HouseMesh.PARAPET)


## The awning and the sign of the shop in bay `k`, which is narrower where the
## building's corner takes some of it.
static func _shop(m: HouseMesh, h: Houses, one: Houses.House, k: int, far: bool, d: float) -> void:
	var foot := m.foot()
	var out := 1.0 if far else -1.0
	var off := m.cut(far)
	var lo := maxf(k * h.rhythm, one.lo + off.x)
	var hi := minf((k + 1) * h.rhythm, one.hi - off.y)
	var a := (lo + hi) * 0.5
	var key := [m.own(), k, out]
	if Houses.roll(key, 41) < 0.42:
		var half := (hi - lo) * AWNING * 0.5
		var edge := d + out * AWNING_OUT
		var top := foot + AWNING_FROM
		var low := foot + AWNING_TO
		var slope: Array[Vector3] = [
			m.p(a - half, top, d),
			m.p(a + half, top, d),
			m.p(a + half, low, edge),
			m.p(a - half, low, edge)
		]
		var up := (m.p(0.0, AWNING_OUT, out * 0.4) - m.p(0.0, 0.0, 0.0)).normalized()
		m.quad(slope, up, HouseMesh.Part.CLOTH)
		m.quad(slope, -up, HouseMesh.Part.CLOTH)
		var drop: Array[Vector3] = [
			m.p(a - half, low, edge),
			m.p(a + half, low, edge),
			m.p(a + half, low - VALANCE, edge),
			m.p(a - half, low - VALANCE, edge)
		]
		var ahead := m.p(0.0, 0.0, out) - m.p(0.0, 0.0, 0.0)
		m.quad(drop, ahead, HouseMesh.Part.CLOTH)
		m.quad(drop, -ahead, HouseMesh.Part.CLOTH)
	if Houses.roll(key, 42) < 0.3 and (k + 1) * h.rhythm <= one.hi - off.y:
		_sign(m, (k + 1) * h.rhythm, foot + h.storey - COURSE.x - ARM_UNDER, d, out)


## A sign at `a` along the row on an arm at height `y`, its trade painted on
## both faces by the shader.
static func _sign(m: HouseMesh, a: float, y: float, d: float, out: float) -> void:
	var reach := SIGN_OFF + SIGN.z
	m.box(a, y, d + out * reach * 0.5, Vector3(ARM, ARM, reach), HouseMesh.Part.DARK)
	var mid := y - ARM - SIGN.y * 0.5
	var at := d + out * (SIGN_OFF + SIGN.z * 0.5)
	m.box(a, mid, at, SIGN, HouseMesh.Part.SIGN)
	for s: float in [-1.0, 1.0]:
		var x := a + s * (SIGN.x * 0.5 + 0.004)
		var near := at - SIGN.z * 0.5
		var away := at + SIGN.z * 0.5
		var low := mid - SIGN.y * 0.5
		var face: Array[Vector3] = [
			m.p(x, low, near),
			m.p(x, low, away),
			m.p(x, low + SIGN.y, away),
			m.p(x, low + SIGN.y, near)
		]
		m.painted(face, m.p(s, 0.0, 0.0) - m.p(0.0, 0.0, 0.0), HouseMesh.Part.SIGN, far_mark(out))


## What the shader adds to a sign's height to know which front it is on.
static func far_mark(out: float) -> float:
	return 2.0 if out > 0.0 else 0.0


## The rounded corners at the ends of a front.
static func _corners(m: HouseMesh, one: Houses.House, d: float, far: bool) -> Array[HouseCorner]:
	var out: Array[HouseCorner] = []
	var off := m.cut(far)
	for low: bool in [true, false]:
		if (off.x if low else off.y) > 0.0:
			out.append(HouseMesh.corner(one, d, d, (0 if low else 1) + (2 if far else 0)))
	return out


static func _crown(
	m: HouseMesh, one: Houses.House, d: float, far: bool, top: float, crown: Crown
) -> void:
	var out := 1.0 if far else -1.0
	var off := m.cut(far)
	var wide := one.hi - one.lo - off.x - off.y
	var mid := (one.lo + off.x + one.hi - off.y) * 0.5
	match crown:
		Crown.EAVE:
			for step: Vector3 in [
				Vector3(EAVE, 0.12, -0.06),
				Vector3(EAVE * 0.62, 0.13, -0.185),
				Vector3(EAVE * 0.34, 0.14, -0.32)
			]:
				var size := Vector3(wide, step.y, step.x)
				m.box(mid, top + step.z, d + out * step.x * 0.5, size, HouseMesh.Part.PALE)
				for c in _corners(m, one, d, far):
					var y := top + step.z
					HouseCorner.course(m, c, y - step.y * 0.5, y + step.y * 0.5, step.x)
		Crown.GABLE:
			var from := top + HouseMesh.PARAPET
			var half := minf(wide * 0.36, 2.2)
			var tall := half * 0.62
			for k in GABLE:
				var share := (k + 0.5) / GABLE
				var reach := half * sqrt(1.0 - share * share)
				var size := Vector3(reach * 2.0, tall / GABLE, HouseMesh.THICK)
				var y := from + tall * share
				m.box(mid, y, d - out * HouseMesh.THICK * 0.5, size, HouseMesh.Part.BLANK)
			var ledge := Vector3(half * 2.0 + 0.3, 0.12, HouseMesh.THICK + 0.24)
			m.box(mid, from, d - out * HouseMesh.THICK * 0.5, ledge, HouseMesh.Part.PALE)
		Crown.POSTS:
			var step := Vector3(wide, 0.16, 0.24)
			m.box(mid, top - 0.02, d + out * 0.12, step, HouseMesh.Part.PALE)
			for k in floori(wide / 2.4):
				var a := one.lo + off.x + (k + 0.5) * wide / floori(wide / 2.4)
				var y := top + HouseMesh.PARAPET + 0.22
				var urn := URN
				m.box(a, y, d - out * HouseMesh.THICK * 0.5, urn, HouseMesh.Part.PALE)
