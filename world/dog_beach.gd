class_name DogBeach
extends RefCounted
## The dogs' beach at Badalona, past the station (docs/specs/badalona.md): a
## fence of split stakes wired together, a little crooked, and the board by its gate.

const KINDS: Array[String] = ["paling", "dog_sign"]
const WOOD: Array[Color] = [Color("#b98f5c"), Color("#a67c4c"), Color("#c9a26d")]
const POST := Color("#7d5f3e")
const WIRE := Color("#8b9093")
const BOARD := Color("#2f6f8f")
const WHITE := Color("#f6f1e6")
const EVERY := 0.135  # m from stake to stake
const POST_EVERY := 2.4
const NAME: Array[String] = ["PLATJA", "DE GOSSOS"]
const PANEL := Vector3(1.9, 1.05, 0.05)
const SIGN_UP := 2.95  # m, the board's middle: over anybody's head


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	var key := "dogs %s %.2f %.2f" % [s.kind.id, s.half.x, s.half.z]
	if not meshes.has(key):
		var t := ToyMesh.new()
		t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
		if s.kind.id == "paling":
			_paling(t, s.half, cache)
		else:
			var post := ToyMesh.paint(cache, "_dogs_post", POST, 0.9)
			t.cylinder(post, s.half.x, s.half.x, s.half.y * 2.0, Vector3.UP * s.half.y, 9)
		meshes[key] = t.mesh()
	return meshes[key]


## The board, over their heads: the name on both its faces, a paw under it.
static func dress(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var t := ToyMesh.new()
	t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
	var post := ToyMesh.paint(cache, "_dogs_post", POST, 0.9)
	var white := ToyMesh.paint(cache, "_dogs_white", WHITE, 0.7)
	var middle := Vector3.UP * SIGN_UP
	var high := SIGN_UP - PANEL.y * 0.5 - s.half.y * 2.0
	t.cylinder(post, s.half.x, s.half.x, high, Vector3.UP * (s.half.y * 2.0 + high * 0.5), 9)
	t.box(white, PANEL + Vector3(0.1, 0.1, -0.02), middle)  # coord-ok
	t.box(ToyMesh.paint(cache, "_dogs_board", BOARD, 0.6), PANEL, middle)
	for face: float in [1.0, -1.0]:
		var on := middle + Vector3.BACK * (face * PANEL.z * 0.5)
		_paw(t, white, on + Vector3(0.0, -0.32, 0.0))  # coord-ok
	var out := t.mesh()
	for face: float in [1.0, -1.0]:
		var turn := Basis(Vector3.UP, 0.0 if face > 0.0 else PI)
		for k in NAME.size():
			var at := middle + Vector3(0.0, 0.23 - 0.27 * k, face * (PANEL.z * 0.5 + 0.01))
			at.y -= s.half.y
			Lettering.onto(out, NAME[k], 0.19, 0.02, Transform3D(turn, at), white)
	var part := MeshInstance3D.new()
	part.name = "Board"
	part.mesh = out
	part.visibility_range_end = GreyboxBuilder.RANGE_LARGE
	node.add_child(part)


static func _paw(t: ToyMesh, mat: Material, at: Vector3) -> void:
	t.ball(mat, 0.085, at, Vector3(1.0, 0.8, 0.2), 8)  # coord-ok
	for k in 4:
		var a := (k - 1.5) * 0.52
		var toe := Vector3(sin(a) * 0.14, cos(a) * 0.14, 0.0)
		t.ball(mat, 0.036, at + toe, Vector3(0.85, 1.15, 0.45), 6)  # coord-ok


## Stakes from end to end, each its own height and lean, two wires and posts.
static func _paling(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var along_x := half.x >= half.z
	var reach := maxf(half.x, half.z)
	var thick := minf(half.x, half.z)
	var rng := RandomNumberGenerator.new()
	rng.seed = roundi(reach * 100.0)
	var turn := Basis.IDENTITY if along_x else Basis(Vector3.UP, PI * 0.5)
	var count := maxi(2, floori(reach * 2.0 / EVERY))
	for k in count:
		var out := lerpf(-reach + 0.05, reach - 0.05, (k + 0.5) / count)
		var high := half.y * 2.0 * rng.randf_range(0.84, 0.97)
		var tint := rng.randi() % WOOD.size()
		var wood := ToyMesh.paint(cache, "_dogs_wood%d" % tint, WOOD[tint], 0.95)
		var lean := Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05))
		var size := Vector3(rng.randf_range(0.03, 0.045), high, 0.022)
		t.box(wood, size, turn * Vector3(out, high * 0.5, 0.0), turn * lean)
	var wire := ToyMesh.paint(cache, "_dogs_wire", WIRE, 0.4, 0.6)
	for up: float in [0.28, 0.76]:
		var y := half.y * 2.0 * up
		var a := turn * Vector3(-reach, y, thick * 0.35)
		t.tube(wire, PackedVector3Array([a, turn * Vector3(reach, y, thick * 0.35)]), 0.008, 4)
	var post := ToyMesh.paint(cache, "_dogs_post", POST, 0.9)
	var posts := maxi(1, roundi(reach * 2.0 / POST_EVERY))
	for k in posts + 1:
		var out := lerpf(-reach + thick, reach - thick, float(k) / posts)
		t.cylinder(post, thick, thick * 0.9, half.y * 2.0, turn * Vector3(out, half.y, 0.0), 7)
