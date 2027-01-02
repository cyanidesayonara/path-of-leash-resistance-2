class_name SceneThings
extends RefCounted
## What the small scenes stand round (docs/specs/street-scenes.md): a grill, a
## phone on a tripod, a towel and heaps of sand. The people are the view's
## (view/scenes/): theirs are bodies to walk into, built and not drawn.

const SOMEBODY := "somebody"
const SLEEPER := "sleeper"
const UNDRAWN: Array[String] = [SOMEBODY, SLEEPER]
const HEAP := "sand_heap"
const GRILL := "beach_grill"
const TRIPOD := "phone_tripod"
const GRATE := 0.8  # m, where the sardines lie
const IRON := Color("#34373c")
const STEEL := Color("#a9aeb2")
const COALS := Color("#ff6a2a")
const WOOD := Color("#a9743f")
const PHONE := Color("#22242b")
const SCREEN := Color("#9fd4e8")
const SAND := Color("#d8b47c")
const WET_SAND := Color("#bd9560")


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if s.kind.id not in [HEAP, GRILL, TRIPOD]:
		return null
	if not meshes.has(s.kind.id):
		var t := ToyMesh.new()
		var foot := Vector3.DOWN * s.half.y
		match s.kind.id:
			HEAP:
				_heap(t, foot, cache)
			GRILL:
				_grill(t, foot, cache)
			TRIPOD:
				_tripod(t, foot, cache)
		meshes[s.kind.id] = t.mesh()
	return meshes[s.kind.id]


## Taller than the loose earth over something lost, and a paddle stuck in it.
static func _heap(t: ToyMesh, foot: Vector3, cache: Dictionary[String, Material]) -> void:
	var dry := ToyMesh.paint(cache, "_scene_sand", SAND, 1.0)
	var wet := ToyMesh.paint(cache, "_scene_wet_sand", WET_SAND, 1.0)
	t.ball(dry, 0.42, foot, Vector3(1.05, 0.72, 1.0), 14)  # coord-ok: a shape
	var top := foot + Vector3(0.12, 0.1, -0.08)  # coord-ok: a shape
	t.ball(wet, 0.27, top, Vector3(1.0, 0.75, 1.0), 11)  # coord-ok: a shape
	for k in 7:
		var a := TAU * k / 7.0 + 0.3
		var out := 0.4 + 0.04 * (k % 3)
		var at := foot + Vector3(cos(a) * out, 0.02, sin(a) * out)
		var big := 0.05 + 0.015 * (k % 3)
		t.ball(wet if k % 2 == 0 else dry, big, at, Vector3(1.0, 0.7, 1.0), 6)  # coord-ok: a shape


## Half an oil drum on legs, red inside, a grate over it.
static func _grill(t: ToyMesh, foot: Vector3, cache: Dictionary[String, Material]) -> void:
	var iron := ToyMesh.paint(cache, "_scene_iron", IRON, 0.6, 0.4)
	var steel := ToyMesh.paint(cache, "_scene_steel", STEEL, 0.35, 0.6)
	var hot := ToyMesh.paint(cache, "_scene_coals", COALS, 0.9)
	for x: float in [-0.42, 0.42]:
		for z: float in [-0.17, 0.17]:
			var top := foot + Vector3(x, 0.52, z)
			var leg := PackedVector3Array([top, foot + Vector3(x * 1.1, 0.02, z * 1.2)])
			t.tube(iron, leg, 0.022, 7)
	for k in 9:  # the drum, staves round its lower half
		var a := PI * (k + 0.5) / 9.0
		var at := foot + Vector3(0.0, GRATE - 0.03 - sin(a) * 0.24, cos(a) * 0.235)
		var stave := Vector3(1.06, 0.024, 0.09)  # coord-ok: a size
		t.box(iron, stave, at, Basis(Vector3.RIGHT, PI - a))
	for x: float in [-0.53, 0.53]:
		var side := foot + Vector3(x, GRATE - 0.13, 0.0)
		t.box(iron, Vector3(0.025, 0.2, 0.42), side)  # coord-ok: a size
	t.box(hot, Vector3(1.0, 0.03, 0.38), foot + Vector3(0.0, GRATE - 0.11, 0.0))  # coord-ok: a size
	for k in 17:
		var x := -0.48 + 0.06 * k
		var bar := Vector3(0.012, 0.012, 0.46)  # coord-ok: a size
		t.box(steel, bar, foot + Vector3(x, GRATE - 0.02, 0.0))
	var wood := ToyMesh.paint(cache, "_scene_wood", WOOD, 0.8)
	var shelf := Vector3(0.96, 0.03, 0.045)  # coord-ok: a size
	t.box(wood, shelf, foot + Vector3(0.0, GRATE - 0.01, -0.232))


## A phone upright on three legs, its eye to +z.
static func _tripod(t: ToyMesh, foot: Vector3, cache: Dictionary[String, Material]) -> void:
	var iron := ToyMesh.paint(cache, "_scene_iron", IRON, 0.6, 0.4)
	var head := foot + Vector3.UP * 1.12
	for k in 3:
		var a := TAU * k / 3.0 + PI * 0.5
		var out := foot + Vector3(cos(a) * 0.2, 0.01, sin(a) * 0.2)
		t.tube(iron, PackedVector3Array([head, out]), 0.014, 6)
	t.ball(iron, 0.035, head, Vector3.ONE, 9)
	var at := head + Vector3.UP * 0.12
	var phone := ToyMesh.paint(cache, "_scene_phone", PHONE, 0.3, 0.3)
	t.box(phone, Vector3(0.1, 0.2, 0.02), at)  # coord-ok: a size
	var screen := ToyMesh.paint(cache, "_scene_screen", SCREEN, 0.2)
	t.box(screen, Vector3(0.086, 0.18, 0.004), at + Vector3.FORWARD * 0.012)  # coord-ok: a size
