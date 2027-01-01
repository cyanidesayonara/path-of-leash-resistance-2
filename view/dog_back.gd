class_name DogBack
extends RefCounted
## How far out a dog's trunk reaches, fur and all, every way round and all
## along: what lies on her (DogCollar, the leash) is kept out of it.

const AXIS_Y := 0.02  # m, the middle it is measured from
const ROUND := 24
const LONG := 0.022  # m, a ring
const LOOKS := 2  # rings each way for a shorter way out

var _from := 0.0  # z of the first ring
var _rings := 0
var _out := PackedFloat32Array()


static func of(torso: Mesh) -> DogBack:
	var me := DogBack.new()
	var points: PackedVector3Array = torso.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var low := INF
	var high := -INF
	for p in points:
		low = minf(low, p.z)
		high = maxf(high, p.z)
	me._from = low
	me._rings = ceili((high - low) / LONG) + 1
	me._out.resize(me._rings * ROUND)
	for p in points:
		var i := roundi((p.z - low) / LONG) * ROUND + posmod(roundi(_way(p) * ROUND), ROUND)
		me._out[i] = maxf(me._out[i], Vector2(p.x, p.y - AXIS_Y).length())
	# a spot no point fell on is as its neighbors
	for r in me._rings:
		for k in ROUND:
			if me._out[r * ROUND + k] == 0.0:
				var beside := me._out[r * ROUND + (k + 1) % ROUND]
				me._out[r * ROUND + k] = maxf(beside, me._out[r * ROUND + posmod(k - 1, ROUND)])
	me._even()
	return me


## A lone hair tip is not her shape: each spot is evened with those round it.
func _even() -> void:
	var was := _out.duplicate()
	for r in _rings:
		for k in ROUND:
			var sum := 0.0
			for dr in range(-1, 2):
				for dk in range(-1, 2):
					var at := clampi(r + dr, 0, _rings - 1) * ROUND + posmod(k + dk, ROUND)
					sum += was[at]
			_out[r * ROUND + k] = sum / 9.0


## How deep `p`, in her trunk's space, is in her (m): the shortest way out, along her or
## straight out. Under 0 it is clear.
func into(p: Vector3) -> float:
	var along := (p.z - _from) / LONG
	if along < 0.0 or along > _rings - 1:
		return -maxf(-along, along - _rings + 1) * LONG
	var turned := _way(p) * ROUND
	var k := int(turned) % ROUND
	var next := (k + 1) % ROUND
	var u := turned - floorf(turned)
	var far := Vector2(p.x, p.y - AXIS_Y).length()
	var r := mini(int(along), _rings - 2)
	var here := lerpf(_reach(r, k, next, u), _reach(r + 1, k, next, u), along - r) - far
	if here <= 0.0:
		return here
	var least := here
	for near in range(r - LOOKS, r + LOOKS + 2):
		var off := (near - along) * LONG
		if absf(off) < least:
			least = minf(least, Vector2(off, maxf(_reach(near, k, next, u) - far, 0.0)).length())
	return least


func _reach(r: int, k: int, next: int, u: float) -> float:
	if r < 0 or r >= _rings:
		return 0.0
	return lerpf(_out[r * ROUND + k], _out[r * ROUND + next], u)


## `p` if it is `clear` of her, or else straight out from her middle until it is.
func out_of(p: Vector3, clear: float) -> Vector3:
	for _k in 6:
		var deep := into(p) + clear
		if deep <= 0.0005 or deep >= 1.0:
			break
		var out := Vector2(p.x, p.y - AXIS_Y)
		out = out.normalized() if out.length() > 0.001 else Vector2(0.0, 1.0)
		p += Vector3(out.x, out.y, 0.0) * deep
	return p


static func _way(p: Vector3) -> float:
	return fposmod(atan2(p.x, p.y - AXIS_Y) / TAU, 1.0)
