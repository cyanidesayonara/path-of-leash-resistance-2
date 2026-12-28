class_name PontPetroli
extends RefCounted
## The Pont del Petroli (docs/specs/badalona.md): an oil pier once, so it stands
## high over the water. A ramp of planks goes up to it between two walls from the
## promenade, and out over the sea it is a timber deck on pairs of concrete
## piles, the old pipes slung under it.

const KIND := "ramp_wall"
const RAMP := "bad_pont_rampa"
const GRADE := 0.1  # what the ramp climbs, m a meter (tools/gen_badalona.py)
const FUNNEL: Array[float] = [6.5, 5.0, 4.0, 3.5]  # half its width, every FLARE m up from its foot
const FLARE := 4.0  # m
const RAIL := 1.05  # m over the planks
const CURB := 0.16  # m of wall over them
const POST_STEP := 1.6  # m
const PILE_STEP := 9.0  # m
const PILE := 0.36  # m
const PILE_DEEP := 7.0  # m under the deck
const CONCRETE := Color("#b4b0a6")
const BEAM := Color("#8a8780")
const PIPE := Color("#6f6a62")
const TUBE := Color("#a7b3b7")
const TIMBER := Color("#a08058")


static func is_ramp(id: String) -> bool:
	return id.begins_with(RAMP)


## Half the ramp's width `up` m from its foot: a funnel at first.
static func half_at(up: float) -> float:
	var n := clampf(up / FLARE, 0.0, FUNNEL.size() - 1.0)
	var k := mini(int(n), FUNNEL.size() - 2)
	return lerpf(FUNNEL[k], FUNNEL[k + 1], n - k)


## How much narrower slab `s` is at its upper end.
static func narrows(s: Solid) -> float:
	var foot := s.id.trim_prefix(RAMP + "_").to_int() - 1
	return half_at((foot + 1) * s.half.z * 2.0) / half_at(foot * s.half.z * 2.0)


## A slab of the ramp, `mesh`, sloped to meet the one before it, and narrowing
## to `narrow` of its width.
static func sloped(mesh: ArrayMesh, half: Vector3, narrow: float) -> ArrayMesh:
	var out := ArrayMesh.new()
	for k in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(k)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in at.size():
			at[i].y += (at[i].z - half.z) * GRADE
			at[i].x *= lerpf(1.0, narrow, clampf(at[i].z / half.z * 0.5 + 0.5, 0.0, 1.0))
		arrays[Mesh.ARRAY_VERTEX] = at
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(k, mesh.surface_get_material(k))
	return out


## A length of the ramp's side, climbing along +x to the box's top: a wall up to
## the planks, and the pier's rail on it.
static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if s.kind.id != KIND:
		return null
	var key := "ramp %.2f %.2f" % [s.half.x, s.half.y]
	if meshes.has(key):
		return meshes[key]
	var t := ToyMesh.new()
	var stone := ToyMesh.paint(cache, "_pont_wall", CONCRETE, 0.95)
	var cap := ToyMesh.paint(cache, "_pont_cap", CONCRETE.lightened(0.18), 0.9)
	var steel := ToyMesh.paint(cache, "_coast_tube", TUBE, 0.4, 0.5)
	var wood := ToyMesh.paint(cache, "_coast_timber", TIMBER, 0.9)
	var h := s.half
	var top := func(x: float) -> float: return h.y - RAIL - (h.x - x) * GRADE
	var low: float = top.call(-h.x)
	var high: float = top.call(h.x)
	for side: float in [-1.0, 1.0]:
		var z := side * h.z * 0.86
		t.sheet(
			stone,
			[
				Vector3(-h.x, -h.y, z),
				Vector3(-h.x, low + CURB, z),
				Vector3(h.x, high + CURB, z),
				Vector3(h.x, -h.y, z)
			],
			Vector3.BACK * side
		)
	var turned := Basis(Vector3.BACK, atan2(high - low, h.x * 2.0))
	var long := Vector2(h.x * 2.0, high - low).length()
	var mid := (low + high) * 0.5
	t.box(cap, Vector3(long, 0.1, h.z * 2.0), Vector3.UP * (mid + CURB), turned)
	t.box(wood, Vector3(long, 0.07, h.z * 1.1), Vector3.UP * (mid + RAIL - 0.035), turned)
	for k in 4:
		var y := mid + lerpf(CURB + 0.18, RAIL - 0.18, k / 3.0)
		t.box(steel, Vector3(long, 0.02, 0.02), Vector3.UP * y, turned)
	var posts := maxi(1, roundi(h.x * 2.0 / POST_STEP))
	for k in posts + 1:
		var x := lerpf(-h.x + 0.03, h.x - 0.03, k / float(posts))
		var foot: float = top.call(x)
		var tall := RAIL - CURB
		t.box(steel, Vector3(0.06, tall, 0.07), Vector3(x, foot + CURB + tall * 0.5, 0.0))
	meshes[key] = t.mesh()
	return meshes[key]


## What a deck over the water stands on: concrete piles in pairs, a beam across
## each and a brace between them, and under the long one the pipes.
static func piles(deck: Solid, cache: Dictionary[String, Material]) -> MeshInstance3D:
	var t := ToyMesh.new()
	var pile := ToyMesh.paint(cache, "pile", CONCRETE, 0.9)
	var beam := ToyMesh.paint(cache, "beam", BEAM, 0.9)
	var under := deck.center.y - deck.half.y
	var tall := under > 1.0
	var n := maxi(2, roundi(deck.half.z * 2.0 / PILE_STEP) + 1)
	for k in n:
		var z := deck.center.z + (float(k) / (n - 1) * 2.0 - 1.0) * (deck.half.z - 1.0)
		var across := Vector3(deck.half.x * 2.0, 0.6, 0.8)
		t.box(beam, across, Vector3(deck.center.x, under - 0.3, z))
		for side: float in [-0.75, 0.75]:
			var at := Vector3(deck.center.x + side * deck.half.x, under - PILE_DEEP * 0.5, z)
			t.cylinder(pile, PILE, PILE, PILE_DEEP, at, 12)
		if tall:
			var low := Vector3(deck.half.x * 1.5, 0.3, 0.4)
			t.box(beam, low, Vector3(deck.center.x, under - 2.6, z))
	for side: float in [-1.0, 1.0]:
		var x := deck.center.x + side * (deck.half.x - 0.12)
		t.box(beam, Vector3(0.24, 0.42, deck.half.z * 2.0), Vector3(x, under - 0.12, deck.center.z))
	if tall and deck.half.z > 10.0:
		var pipe := ToyMesh.paint(cache, "_pont_pipe", PIPE, 0.55, 0.3)
		for x: float in [-0.5, 0.0, 0.6]:
			var from := Vector3(deck.center.x + x, under - 0.85, deck.center.z - deck.half.z)
			var to := from + Vector3.BACK * deck.half.z * 2.0
			t.tube(pipe, PackedVector3Array([from, to]), 0.2 if x > 0.0 else 0.14, 10)
	var mi := MeshInstance3D.new()
	mi.name = "Piles_%s" % deck.id
	mi.mesh = t.mesh()
	return mi
