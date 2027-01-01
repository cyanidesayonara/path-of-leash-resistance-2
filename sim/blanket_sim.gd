class_name BlanketSim
extends RefCounted
## The blankets things are sold on (docs/specs/street-life.md, Sellers). One of those who
## sell whistles, now and then or at a bark, and whoever hears it has theirs over the
## shoulder and is only standing there. A while later it is all out again.

const EVERY := Vector2(70.0, 150.0)  # s from one whistle to the next, with no dog in it
const EARSHOT := 26.0  # m from who whistles
const BARK := 7.0  # m, a dog that near them sets it off
const AWAY := 11.0  # s
const ONE_BY_ONE := 1.6  # s more for each: they do not all trust it at once
const LOOKS := Vector2(1.0, 1.9)  # rad to either side and rad/s, up and down the street

var ids: Array[String] = []
## Who of the crowd sells on it, and how long it stays away, s.
var sellers := PackedInt32Array()
var left := PackedFloat64Array()
## How many whistles there were, and which blanket's seller gave the last.
var whistles := 0
var by := -1
var _rng: SimRng
var _next := INF
var _spots := PackedInt32Array()


## The id of the blanket that whoever stands at `at` sells on, or "".
static func sold_at(layout: Layout, at: Vector3) -> String:
	for s in layout.solids:
		if s.kind.id == "manta" and s.center.distance_to(at) < StreetDay.ROUND_IT:
			return s.id
	return ""


func add(id: String, seller: int) -> void:
	ids.append(id)
	sellers.append(seller)
	left.append(0.0)


func away(k: int) -> bool:
	return left[k] > 0.0


func step(world: SimWorld, dt: float) -> void:
	if ids.is_empty():
		return
	if _rng == null:
		_rng = SimRng.for_system(world.world_seed, "blankets")
		_next = _rng.range_float(EVERY.x, EVERY.y)
		for id in ids:
			_spots.append(_spot_of(world.business, id))
	_next -= dt
	if _next <= 0.0:
		_whistle(world.crowd, _rng.range_int(0, ids.size() - 1))
	for k in ids.size():
		if left[k] > 0.0:
			left[k] = maxf(0.0, left[k] - dt)
			_look_about(world.crowd, sellers[k], left[k])
		if _spots[k] >= 0:
			world.business.gone[_spots[k]] = 1 if away(k) else 0


## A bark at `from`.
func startle(crowd: CrowdSim, from: Vector3) -> void:
	for k in ids.size():
		if not away(k) and crowd.pos[sellers[k]].distance_to(from) < BARK:
			_whistle(crowd, k)
			return


func write_state(out: StreamPeerBuffer) -> void:
	if ids.is_empty():
		return
	out.put_double(_next)
	for t in left:
		out.put_double(t)


func _whistle(crowd: CrowdSim, k: int) -> void:
	whistles += 1
	by = k
	_next = _rng.range_float(EVERY.x, EVERY.y) if _rng != null else EVERY.y
	var from := crowd.pos[sellers[k]]
	var heard := 0
	for j in ids.size():
		if crowd.pos[sellers[j]].distance_to(from) < EARSHOT:
			left[j] = AWAY + ONE_BY_ONE * heard
			heard += 1


## Who, me?
static func _look_about(crowd: CrowdSim, i: int, t: float) -> void:
	if not crowd.minds.own(i) or crowd.pos[i] != crowd.rests_at(i):
		return
	var a := LOOKS.x * SimMath.sin(t * LOOKS.y)
	var r := crowd.rests[i]
	var c := SimMath.cos(a)
	var s := SimMath.sin(a)
	crowd.facing[i] = Vector3(r.x * c + r.z * s, 0.0, r.z * c - r.x * s)


static func _spot_of(business: DogBusiness, id: String) -> int:
	for k in business.spots.size() if business != null else 0:
		if business.spots[k].id == id:
			return k
	return -1
