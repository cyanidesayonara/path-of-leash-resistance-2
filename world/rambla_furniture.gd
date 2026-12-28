class_name RamblaFurniture
extends RefCounted
## What stands on Badalona's Rambla and over its main street
## (docs/specs/badalona.md), after the portfolio walk's, which was drawn from the
## place: the town's benefactor on his pedestal, two bronze boys at leapfrog on a
## plate of rusty steel, canvas shades over the terraces between boxes of
## greenery, and the steel arch with the street's round sign. A solid's one mesh
## stays inside its collider; what overhangs is above a standing human.

const KINDS: Array[String] = ["benefactor", "leapfrog", "terrace_box", "arch_post"]
const STONE := Color("#d9cfbc")
const STONE_LOW := Color("#bfb5a1")
const GRANITE := Color("#a9a59b")
const EARTH := Color("#6a523c")
const LEAF := Color("#557a43")
const RUST := Color("#74442c")
const FRAME := Color("#2c333c")
const CANVAS := Color("#ece8dc")
const WOOD := Color("#8b6a49")
const STEEL := Color("#4a5057")
const BLUE := Color("#2a5aa8")
const INK := Color("#f2efe6")
const STEPS: Array[Vector2] = [Vector2(0.96, 0.3), Vector2(0.8, 0.26), Vector2(0.66, 0.28)]
const SHAFT := Vector2(0.52, 1.5)  # m, half its width and its height
const PLAQUE := Vector3(0.05, 0.5, 0.74)  # m, the plate on its side
const MAN := 1.3  # over the size he is sculpted at
const PLATE := Vector3(1.15, 0.08, 2.05)  # m, what the boys play on
const BOYS := 1.12
const SHADE := 2.75  # m, a terrace's canvas over the ground
const SHADE_WIDE := 3.6  # m from one box of greenery to the next
const VALANCE := 0.2
const ACCENTS: Array[Color] = [Color("#2a5aa8"), Color("#2f6b4f"), Color("#b5700a")]
const ARCH_SIDE := 4.3  # m, where the arch leaves its posts
const ARCH_RISE := 1.5
const ARCH_WIDE := 10.6  # m, between its posts
const DISC := 0.72  # m


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	var key := "rambla %s" % s.kind.id
	if meshes.has(key):
		return meshes[key]
	var t := ToyMesh.new()
	var foot := Vector3.DOWN * s.half.y
	t.frame = Transform3D(Basis.IDENTITY, foot)
	match s.kind.id:
		"benefactor":
			var top := _pedestal(t, s.half, cache)
			meshes[key] = _with_statue(t.mesh(), "roca", foot + Vector3.UP * top, MAN)
		"leapfrog":
			var rust := ToyMesh.paint(cache, "_rambla_rust", RUST, 0.92, 0.1)
			t.box(rust, s.half * 2.0, Vector3.UP * s.half.y)
			meshes[key] = t.mesh()
		"terrace_box":
			_greenery(t, s.half, cache)
			meshes[key] = t.mesh()
		"arch_post":
			var steel := ToyMesh.paint(cache, "_rambla_steel", STEEL, 0.5, 0.4)
			var r := s.radius()
			t.cylinder(steel, r, r, 0.12, Vector3.UP * 0.06, 10)
			t.cylinder(steel, r * 0.86, r * 0.8, s.half.y * 2.0, Vector3.UP * s.half.y, 10)
			meshes[key] = t.mesh()
	return meshes[key]


static func _with_statue(
	out: ArrayMesh, named: String, at: Vector3, big: float, yaw := 0.0
) -> ArrayMesh:
	var stand := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * big)
	var st := SurfaceTool.new()
	st.append_from(Statues.mesh(named), 0, Transform3D(stand, at))
	st.commit(out)
	out.surface_set_material(out.get_surface_count() - 1, Statues.bronze())
	return out


## A bed of low green in a granite curb, three steps and a tall block with a
## bronze plate; how high its top is.
static func _pedestal(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> float:
	var stone := ToyMesh.paint(cache, "_rambla_stone", STONE, 0.86)
	var low := ToyMesh.paint(cache, "_rambla_stone_low", STONE_LOW, 0.9)
	var curb := ToyMesh.paint(cache, "_rambla_curb", GRANITE, 0.9)
	var leaf := ToyMesh.paint(cache, "_rambla_leaf", LEAF, 0.95)
	t.box(
		ToyMesh.paint(cache, "_rambla_earth", EARTH, 1.0),
		Vector3(half.x * 1.9, 0.1, half.z * 1.9),
		Vector3.UP * 0.05
	)
	for side: float in [-1.0, 1.0]:
		var at := half.x - 0.1
		t.box(curb, Vector3(half.x * 2.0, 0.2, 0.2), Vector3(0.0, 0.1, side * at))
		t.box(curb, Vector3(0.2, 0.2, half.z * 2.0 - 0.4), Vector3(side * at, 0.1, 0.0))
		for end: float in [-1.0, 1.0]:
			var bush := Vector3(side, 0.0, end) * (half.x - 0.42) + Vector3.UP * 0.24
			t.ball(leaf, 0.24, bush, Vector3(1.0, 0.8, 1.0), 9)  # coord-ok
	var y := 0.0
	for k in STEPS.size():
		var step := STEPS[k]
		var mat := low if k % 2 == 0 else stone
		t.box(mat, Vector3(step.x * 2.0, step.y, step.x * 2.0), Vector3.UP * (y + step.y * 0.5))
		y += step.y
	var block := Vector3(SHAFT.x * 2.0, SHAFT.y, SHAFT.x * 2.0)
	t.box(stone, block, Vector3.UP * (y + SHAFT.y * 0.5))
	var plate := ToyMesh.paint(cache, "_rambla_plate", Color("#4a3a2c"), 0.45, 0.5)
	t.box(plate, PLAQUE, Vector3(SHAFT.x + 0.01, y + SHAFT.y * 0.55, 0.0))
	y += SHAFT.y
	for cap: Vector2 in [Vector2(SHAFT.x + 0.08, 0.14), Vector2(SHAFT.x + 0.16, 0.12)]:
		t.box(low, Vector3(cap.x * 2.0, cap.y, cap.x * 2.0), Vector3.UP * (y + cap.y * 0.5))
		y += cap.y
	return y


## A timber box of greenery with a post of the shade at each end.
static func _greenery(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var wood := ToyMesh.paint(cache, "_rambla_wood", WOOD, 0.88)
	var leaf := ToyMesh.paint(cache, "_rambla_leaf", LEAF, 0.95)
	var iron := ToyMesh.paint(cache, "_rambla_frame", FRAME, 0.5, 0.4)
	var long := half.z * 2.0 - 0.24
	for k in 3:
		var size := Vector3(half.x * 2.0, 0.15, long)
		t.box(wood, size, Vector3.UP * (0.12 + k * 0.17))
	t.box(iron, Vector3(half.x * 1.7, 0.52, long - 0.05), Vector3.UP * 0.28)
	var n := 6
	for k in n:
		var z := (k + 0.5) / n * long - long * 0.5
		var tall := 0.24 + 0.05 * (k * 7 % 3)
		t.ball(leaf, half.x * 0.98, Vector3(0.0, 0.62, z), Vector3(1.0, tall / half.x, 1.35), 8)
	for end: float in [-1.0, 1.0]:
		var at := Vector3(0.0, half.y, end * (half.z - 0.045))
		t.box(iron, Vector3(0.09, half.y * 2.0, 0.09), at)


static func dress(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var t := ToyMesh.new()
	t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
	if s.kind.id == "terrace_box" and s.variant == "shade":
		_shade(t, s, cache)
	elif s.kind.id == "arch_post" and s.variant == "arch":
		_arch(t, cache)
	elif s.kind.id == "leapfrog":
		var rust := ToyMesh.paint(cache, "_rambla_rust", RUST, 0.92, 0.1)
		t.box(rust, PLATE, Vector3.UP * (s.half.y * 2.0 + PLATE.y * 0.5))
	else:
		return
	var over := t.mesh()
	if s.variant == "arch":
		_sign(over, s, cache)
	elif s.kind.id == "leapfrog":
		var on := Vector3.UP * (s.half.y + PLATE.y)
		over = _with_statue(over, "leapfrog", on, BOYS, PI * 0.5)
	var mi := MeshInstance3D.new()
	mi.name = "Over"
	mi.mesh = over
	mi.visibility_range_end = GreyboxBuilder.RANGE_LARGE
	node.add_child(mi)


## Canvas from this box's posts over to the next one's, +x of it.
static func _shade(t: ToyMesh, s: Solid, cache: Dictionary[String, Material]) -> void:
	var iron := ToyMesh.paint(cache, "_rambla_frame", FRAME, 0.5, 0.4)
	var canvas := ToyMesh.cloth(cache, "_rambla_canvas", CANVAS)
	var pick := absi(s.id.hash()) % ACCENTS.size()
	var band := ToyMesh.paint(cache, "_rambla_band_%d" % pick, ACCENTS[pick], 0.85)
	var deep := s.half.z
	var mid := SHADE_WIDE * 0.5
	for end: float in [-1.0, 1.0]:
		var z := end * (deep - 0.045)
		t.box(iron, Vector3(SHADE_WIDE, 0.08, 0.08), Vector3(mid, SHADE, z))
	for k in 3:
		t.box(iron, Vector3(0.06, 0.06, deep * 2.0), Vector3(mid * k, SHADE, 0.0))
	# five strips that sag a little between the rafters, pitched to the street
	var out := deep + 0.14
	for k in 10:
		var x0 := SHADE_WIDE * k / 10.0
		var x1 := SHADE_WIDE * (k + 1) / 10.0
		var y0 := SHADE + 0.16 - 0.07 * absf(sin(k / 10.0 * TAU))
		var y1 := SHADE + 0.16 - 0.07 * absf(sin((k + 1) / 10.0 * TAU))
		var strip: Array[Vector3] = [
			Vector3(x0, y0 + 0.1, -out),
			Vector3(x1, y1 + 0.1, -out),
			Vector3(x1, y1, out),
			Vector3(x0, y0, out)
		]
		t.sheet(canvas, strip, Vector3.UP)
	for end: float in [-1.0, 1.0]:
		var lift := 0.05 - 0.05 * end
		var at := Vector3(mid, SHADE + 0.05 + lift, end * out)
		t.box(canvas, Vector3(SHADE_WIDE + 0.06, VALANCE, 0.03), at)
		var stripe := at + Vector3.DOWN * VALANCE * 0.32
		t.box(band, Vector3(SHADE_WIDE + 0.07, 0.05, 0.04), stripe)


## Two steel tubes in a bow from this post to the other one, +x of it.
static func _arch(t: ToyMesh, cache: Dictionary[String, Material]) -> void:
	var steel := ToyMesh.paint(cache, "_rambla_steel", STEEL, 0.5, 0.4)
	var wide := ARCH_WIDE
	for low: float in [0.0, 0.42]:
		var line := PackedVector3Array()
		for k in 17:
			var u := k / 16.0
			var y := ARCH_SIDE - low + ARCH_RISE * sin(PI * u)
			line.append(Vector3(wide * u, y, 0.0))
		t.tube(steel, line, 0.055, 7)
	for k in range(1, 12):
		var u := k / 12.0
		var y := ARCH_SIDE + ARCH_RISE * sin(PI * u)
		t.box(steel, Vector3(0.035, 0.42, 0.035), Vector3(wide * u, y - 0.21, 0.0))  # coord-ok


## The street's name on a blue disc under the middle of the arch, both sides.
static func _sign(out: ArrayMesh, s: Solid, cache: Dictionary[String, Material]) -> void:
	var t := ToyMesh.new()
	var at := Vector3(ARCH_WIDE * 0.5, ARCH_SIDE + ARCH_RISE - 0.42 - DISC, 0.0)
	at.y -= s.half.y
	var lying := Basis(Vector3.RIGHT, PI * 0.5)
	var white := ToyMesh.paint(cache, "_rambla_ink", INK, 0.6)
	t.cylinder(white, DISC, DISC, 0.08, at, 28, lying)
	t.cylinder(ToyMesh.paint(cache, "_rambla_blue", BLUE, 0.5), 0.66, 0.66, 0.1, at, 28, lying)
	var disc := t.mesh()
	for k in disc.get_surface_count():
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, disc.surface_get_arrays(k))
		out.surface_set_material(out.get_surface_count() - 1, disc.surface_get_material(k))
	for side: float in [0.0, PI]:
		var face := Transform3D(Basis(Vector3.UP, side), at)
		var ahead := Vector3(0.0, 0.0, 0.055)  # coord-ok
		Lettering.onto(
			out, "CARRER", 0.17, 0.03, face.translated_local(ahead + Vector3.UP * 0.1), white
		)
		Lettering.onto(
			out, "DEL MAR", 0.17, 0.03, face.translated_local(ahead + Vector3.DOWN * 0.24), white
		)
