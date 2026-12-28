class_name GuellUpper
extends RefCounted
## The top of Park Güell and its far corners (docs/specs/park-guell.md): the
## leaning columns of the viaduct and of the washerwoman's porch, what they
## carry, the path's stone balls and the three crosses.

const KINDS: Array[String] = [
	"leaning_column", "viaduct_beam", "wave_vault", "stone_ball", "stone_cross"
]
const VIADUCT := "guell_viaduct"
const SAND := Color("#c9ab78")
const LEAN := 0.11  # rad, a column's, out along its own z
const BAY := 6.0  # m between the viaduct's columns
const RIBS := 9  # pieces of the wave, wall to edge
const RIB_EVERY := 6.3  # m between the porch's columns


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	var key := "guell_upper %s %.2f %.2f" % [s.kind.id, s.half.x, s.half.y]
	if not meshes.has(key):
		var t := ToyMesh.new()
		t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
		match s.kind.id:
			"leaning_column":
				_column(t, s.half, cache)
			"viaduct_beam":
				_beam(t, s.half, cache)
			"wave_vault":
				_wave(t, s.half, cache)
			"stone_ball":
				_ball(t, s.half, cache)
			"stone_cross":
				_cross(t, s.half, cache)
		meshes[key] = t.mesh()
	return meshes[key]


static func _sand(cache: Dictionary[String, Material]) -> Material:
	return ToyMesh.paint(cache, "_guell_sand", SAND, 0.9)


## Rough stones piled up like a palm: a thick foot, a waist, and a head that
## opens under what it holds. The whole of it leans.
static func _column(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var rubble := BrokenTiles.paint(cache, "rubble")
	var r := half.x
	var tall := half.y * 2.0
	var shape := PackedVector2Array(
		[
			Vector2(r, 0.0),
			Vector2(r * 0.86, tall * 0.12),
			Vector2(r * 0.62, tall * 0.4),
			Vector2(r * 0.62, tall * 0.7),
			Vector2(r * 1.0, tall * 0.87),
			Vector2(r * 2.1, tall)
		]
	)
	var feet := t.frame
	t.frame = feet * Transform3D(Basis(Vector3.RIGHT, LEAN), Vector3.ZERO)
	t.lathe(rubble, shape, Vector3.ZERO, 10)
	t.frame = feet


## The viaduct's edge: a rough beam, and from every column a stone fan up into it.
static func _beam(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var rubble := BrokenTiles.paint(cache, "rubble")
	var long := half.x * 2.0
	var tall := half.y * 2.0
	t.box(rubble, Vector3(long, tall, half.z * 2.0), Vector3.UP * half.y)
	t.box(_sand(cache), Vector3(long, 0.16, half.z * 2.0 + 0.2), Vector3.UP * (tall - 0.08))
	for k in int(long / BAY) + 1:
		var x := 2.0 + k * BAY - half.x
		if x > half.x - 0.5:
			break
		var fan := PackedVector2Array([Vector2(0.62, -0.06), Vector2(1.3, tall * 0.7)])
		t.lathe(rubble, fan, Vector3(x, 0.0, 0.0), 9)


## The porch's roof: from the wall it leans on it curls over like a wave about
## to break, to the heads of its columns.
static func _wave(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var rubble := BrokenTiles.paint(cache, "rubble")
	var long := half.x * 2.0
	var tall := half.y * 2.0
	var last := Vector3.ZERO
	for k in RIBS + 1:
		var a := PI * k / RIBS
		var at := Vector3(0.0, 0.12 + sin(a) * (tall - 0.7), cos(a) * (half.z - 0.2))
		if k > 0:
			var mid := (at + last) * 0.5
			var tilt := Basis(Vector3.RIGHT, atan2(last.y - at.y, at.z - last.z) + PI)
			t.box(rubble, Vector3(long, 0.5, at.distance_to(last) + 0.2), mid, tilt)
		last = at
	for k in int(long / RIB_EVERY) + 1:  # a rib over each column
		var x := clampf(1.0 + k * RIB_EVERY - half.x, 0.3 - half.x, half.x - 0.3)
		var rib := PackedVector3Array()
		for j in RIBS + 1:
			var a := PI * j / RIBS
			rib.append(Vector3(x, sin(a) * (tall - 0.95), cos(a) * (half.z - 0.45)))
		t.tube(rubble, rib, 0.22, 6)


static func _ball(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := _sand(cache)
	var r := half.x
	t.cylinder(stone, r * 0.6, r * 0.5, 0.2, Vector3.UP * 0.1, 10)
	t.ball(stone, r, Vector3.UP * (half.y * 2.0 - r), Vector3.ONE, 14)


static func _cross(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := _sand(cache)
	var rubble := BrokenTiles.paint(cache, "rubble")
	var tall := half.y * 2.0
	var r := half.x
	t.cylinder(rubble, r, r * 0.7, 0.9, Vector3.UP * 0.45, 9)
	t.box(stone, Vector3(0.42, tall - 0.8, 0.42), Vector3.UP * (tall * 0.5 + 0.4))
	t.box(stone, Vector3(1.7, 0.42, 0.42), Vector3.UP * (tall - 0.9))  # coord-ok: sculpted


## The viaduct's underside: rough vaults, one over every bay.
static func dress_viaduct(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var rubble := BrokenTiles.paint(cache, "rubble")
	var t := ToyMesh.new()
	var under := -s.half.y - 0.04
	var size := Vector3(s.half.x * 2.0, 0.08, s.half.z * 2.0)
	t.box(_sand(cache), size, Vector3.UP * under)
	for k in int(size.x / BAY) + 1:
		var x := 2.0 + k * BAY - s.half.x
		if x > s.half.x - 0.5:
			break
		var rib := PackedVector3Array()
		for j in RIBS + 1:
			var f := float(j) / RIBS
			var z := lerpf(s.half.z - 0.6, -s.half.z, f)
			rib.append(Vector3(x, under - 0.5 + 0.4 * sin(PI * f), z))
		t.tube(rubble, rib, 0.34, 6)
	var mi := MeshInstance3D.new()
	mi.name = "Ceiling"
	mi.mesh = t.mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
