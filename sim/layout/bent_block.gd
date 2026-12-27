class_name BentBlock
extends RefCounted
## What a body or a leash meets of a block along a street that bends (Bend):
## boxes, as everything in the sim is. Its walls are a slab for each turn, laid
## along the wall as it stands, and the block between them fills in behind.

const SLAB := 3.2  # m, a wall's slab, inward
const BEHIND := 2.0  # m from the walls to the fill between them


## `whole` in pieces, from north to south.
static func pieces(whole: Solid, bend: Bend) -> Array[Solid]:
	var out: Array[Solid] = []
	var z0 := whole.center.z - whole.half.z
	var z1 := whole.center.z + whole.half.z
	var cuts := bend.breaks(z0, z1)
	for i in range(1, cuts.size()):
		var a := cuts[i - 1]
		var b := cuts[i]
		var from := bend.at(a)
		var to := bend.at(b)
		if is_equal_approx(from, to):
			out.append(_box(whole, out.size(), a, b, from, 0.0))
			continue
		out.append(_box(whole, out.size(), a, b, (from + to) * 0.5, BEHIND))
		for side: float in [-1.0, 1.0]:
			var wall := whole.center.x + side * whole.half.x
			out.append(
				_slab(whole, out.size(), Vector2(wall + from, a), Vector2(wall + to, b), side)
			)
	return out


## The paving of a street that bends, as wide as it wanders: what is too much lies
## under the houses.
static func floor_of(whole: Solid, bend: Bend) -> Array[Solid]:
	var half := whole.half + Vector3(bend.most(), 0.0, 0.0)
	return [
		Solid.make("%s~0" % whole.id, whole.kind, whole.district, whole.center, half),
	]


static func _box(whole: Solid, n: int, a: float, b: float, by: float, less: float) -> Solid:
	var c := Vector3(whole.center.x + by, whole.center.y, (a + b) * 0.5)
	var half := Vector3(whole.half.x - less, whole.half.y, (b - a) * 0.5)
	return Solid.make("%s~%d" % [whole.id, n], whole.kind, whole.district, c, half)


static func _slab(whole: Solid, n: int, a: Vector2, b: Vector2, side: float) -> Solid:
	var id := "%s~%d" % [whole.id, n]
	var half := Vector2(whole.half.y, SLAB * 0.5)
	var out := Solid.along(id, whole.kind, whole.district, a, b, whole.bottom(), half)
	var way := (b - a).normalized()
	var inward := Vector2(-side * way.y, side * way.x) * SLAB * 0.5
	out.center += Vector3(inward.x, 0.0, inward.y)
	return out
