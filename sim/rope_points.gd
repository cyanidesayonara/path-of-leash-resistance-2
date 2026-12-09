class_name RopePoints
extends RefCounted
## Pushes on the rope's points that need no obstacle geometry: off the
## character bodies near it and onto the floor (RopeSim's inner loops).


## Filters character bodies to those near the rope's XZ box; returns own_dog's
## index in the filtered arrays (or -1).
static func filter_bodies(
	bodies: Array[Vector4],
	own_dog: int,
	lo: Vector2,
	hi: Vector2,
	pad: float,
	clear: float,
	bx: PackedFloat64Array,
	btop: PackedFloat64Array,
	bz: PackedFloat64Array,
	br: PackedFloat64Array
) -> int:
	bx.clear()
	btop.clear()
	bz.clear()
	br.clear()
	var own := -1
	for k in bodies.size():
		var b := bodies[k]
		var want := b.w + clear
		if (
			b.x + want < lo.x - pad
			or b.x - want > hi.x + pad
			or b.z + want < lo.y - pad
			or b.z - want > hi.y + pad
		):
			continue
		if k == own_dog:
			own = bx.size()
		bx.append(b.x)
		btop.append(b.y + clear)
		bz.append(b.z)
		br.append(want)
	return own


## Slip-only, non-contact push out of nearby upright character bodies. A
## body taller than LEG_ROOM_FROM above a point's floor (a person, not the
## dog) leaves the bottom FEET_GAP of it free: a leash on the pavement
## slides under a person's shoes instead of ringing their feet (PR 13
## playtest: slack after a fling cinched round the human's legs).
static func push_bodies(
	points: PackedVector3Array,
	lifted: PackedByteArray,
	floors: PackedFloat64Array,
	bx: PackedFloat64Array,
	btop: PackedFloat64Array,
	bz: PackedFloat64Array,
	br: PackedFloat64Array,
	own_dog: int
) -> void:
	var n := points.size()
	for k in bx.size():
		var cx := bx[k]
		var top_y := btop[k]
		var cz := bz[k]
		var want := br[k]
		var want2 := want * want
		var first := 2 if k == own_dog else 1
		for i in range(first, n - 1):
			var p := points[i]
			var dx := p.x - cx
			if absf(dx) >= want:
				continue
			var dz := p.z - cz
			if absf(dz) >= want:
				continue
			if p.y >= top_y:
				continue
			if (
				i < floors.size()
				and top_y - floors[i] > RopeObstacles.LEG_ROOM_FROM
				and p.y - floors[i] < RopeObstacles.FEET_GAP
			):
				continue
			var d2 := dx * dx + dz * dz
			if d2 < want2:
				var span := sqrt(d2)
				if top_y - p.y < want - span:
					points[i] = Vector3(p.x, top_y, p.z)
					lifted[i] = 1
				elif span > 1e-5:
					var sc := want / span
					points[i] = Vector3(cx + dx * sc, p.y, cz + dz * sc)
				else:
					points[i] = Vector3(cx + want, p.y, cz)


## RopeSim's point push with nothing near but the floor, the common case:
## its writes, without the obstacle loops.
static func push_onto_floors(
	points: PackedVector3Array,
	floors: PackedFloat64Array,
	grounded: PackedByteArray,
	lifted: PackedByteArray,
	on_top: PackedByteArray
) -> void:
	on_top.fill(0)
	grounded.fill(0)
	for i in range(1, points.size() - 1):
		var p := points[i]
		var f := floors[i]
		if p.y <= f:
			grounded[i] = 1
			lifted[i] = 1
			if f != p.y:
				points[i] = Vector3(p.x, f, p.z)
