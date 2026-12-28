class_name PlazaFurniture
extends RefCounted
## Kiosks, terraces, bollards, hydrants, flower beds, railings and small
## litter in the barri's style (docs/specs/barri-style.md, Street
## furniture). Like StreetFurniture: a solid's one mesh stays inside its
## collider's box, and what overhangs it (awnings, roofs, parasols) is
## dressing above a standing human.

const CREAM := Color("#d9cdb4")
const DARK := Color("#2a2826")
const PILONA := Color("#4b5054")
const BAND := Color("#e9e6da")
const IRON := Color("#262c30")
const ALUMINIUM := Color("#a9adac")
const MARBLE := Color("#bdb7aa")
const TIMBER := Color("#a9835a")
const TIMBER_PALE := Color("#c0a077")
const STRAW := Color("#b99a5e")
const LIMESTONE := Color("#b9ab92")
const SOIL := Color("#4a3a2c")
const WET_SAND := Color("#a9875a")
const POT_PLANT := Color("#5e7d40")
const HYDRANT_RED := Color("#a83a30")
const CAP_GREY := Color("#8d9190")
const ROPE_CREAM := Color("#d8cba6")
const FLOAT_ORANGE := Color("#c9622f")
## The kiosk's covers and posters: faded print, never the accents.
const PRINT: Array[Color] = [
	Color("#b5574a"),
	Color("#d9b65a"),
	Color("#4f7a86"),
	Color("#e3dccb"),
	Color("#6b7d55"),
	Color("#8a6480"),
]
const PARASOLS: Array[Color] = [Color("#b8563c"), Color("#3c6e5c"), Color("#c79a4a")]
const FLOWERS: Array[Color] = [Color("#c9587a"), Color("#e0ad48"), Color("#efe9dc")]
const PARASOL_R := 1.2  # m
const SPADE := Vector3(0.022, 0.3, 0.022)
const BUSH := Vector3(1.0, 0.8, 1.0)
const GORES := 8  # a parasol's panels
const RAIL_STEP := 1.6  # m between railing posts
const FLOAT_STEP := 2.0  # m between the swim line's floats
const KINDS: Array[String] = [
	"kiosk", "cafe_table", "cafe_chair", "bollard", "hydrant", "flower_bed", "guardrail", "pilona"
]


## The one mesh for `s`, in its node's frame; null for a kind drawn
## elsewhere. `face` is the quarter turns a chair is given to its table.
static func mesh_for(
	s: Solid,
	style: BarriStyle,
	cache: Dictionary[String, Material],
	meshes: Dictionary[String, Mesh],
	face := 0
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	var look := _look(s)
	var key := "%s_%s_%d_%.2f_%.2f_%.2f" % [s.kind.id, look, face, s.half.x, s.half.y, s.half.z]
	if not meshes.has(key):
		var t := ToyMesh.new()
		match s.kind.id:
			"kiosk":
				if look == "tower":
					Kiosks.tower_base(t, s.half, cache)
				else:
					Kiosks.body(t, s.half, look == "beach", style, cache)
			"cafe_table":
				_table(t, s.half, look == "beach", cache)
			"cafe_chair":
				_chair(t, s.half, face, look == "beach", style, cache)
			"bollard":
				_bollard(t, s.half, style, cache)
			"pilona":
				_pilona(t, s.half, cache)
			"hydrant":
				_hydrant(t, s.half, cache)
			"flower_bed":
				_bed(t, s.half, look == "beach", style, cache)
			"guardrail":
				_guardrail(t, s.half, look, cache)
		meshes[key] = t.mesh()
	return meshes[key]


## Which drawing of its kind `s` is: the beach's own, the clock tower's
## base, a pond's kerb, a swim line; else the street's.
static func _look(s: Solid) -> String:
	if s.id.begins_with("vila_clock"):
		return "tower"
	if s.id.begins_with("xiringuito") or s.id.begins_with("beach_"):
		return "beach"
	if s.id.begins_with("sea_edge"):
		return "swim_line"
	if s.kind.id == "guardrail":
		return "kerb" if s.half.y < 0.25 else "railing"
	return "street"


## A loose prop's mesh, in its body's frame, within its collider; null for
## one drawn as its plain shape.
static func loose_mesh(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	var profile: Array[Vector2] = []
	var key := "loose_" + s.kind.id
	if meshes.has(key):
		return meshes[key]
	var t := ToyMesh.new()
	var main := ToyMesh.paint(cache, key, s.kind.color, 0.8)
	match s.kind.id:
		"bottle":
			main.roughness = 0.15
			profile = [
				Vector2(0.95, 0),
				Vector2(1, 0.03),
				Vector2(1, 0.58),
				Vector2(0.42, 0.76),
				Vector2(0.4, 1)
			]
		"cup":
			profile = [Vector2(0.7, 0), Vector2(1, 0.95), Vector2(1, 1), Vector2(0.85, 0.85)]
		"flower_pot":
			profile = [
				Vector2(0.68, 0),
				Vector2(0.84, 0.5),
				Vector2(1, 0.52),
				Vector2(1, 0.68),
				Vector2(0.86, 0.68),
				Vector2(0.84, 0.6)
			]
			var leaf := StreetFurniture.foliage(cache, POT_PLANT)
			for k in 6:
				var a := TAU * float(k) / 6.0
				var out := Vector3(sin(a), 0.0, cos(a)) * s.half.x * 0.5
				t.ball(leaf, s.half.x * 0.52, out + Vector3.UP * s.half.y * 0.55, Vector3.ONE, 6)
			t.ball(leaf, s.half.x * 0.5, Vector3.UP * s.half.y * 0.75)
		"traffic_cone":
			var band := ToyMesh.paint(cache, "_awning_b", CREAM, 0.88)
			t.box(
				main,
				Vector3(s.half.x * 2.0, 0.03, s.half.x * 2.0),
				Vector3(0, -s.half.y + 0.015, 0)
			)
			profile = [Vector2(0.78, 0.05), Vector2(0.56, 0.4)]
			_turned(t, band, s.half, [Vector2(0.56, 0.4), Vector2(0.4, 0.66)])
			_turned(t, main, s.half, [Vector2(0.4, 0.66), Vector2(0.18, 1), Vector2(0, 1)])
		"cardboard_box":
			t.box(main, s.half * 2.0, Vector3.ZERO)
			var tape := ToyMesh.paint(cache, "_box_tape", s.kind.color.darkened(0.25), 0.4)
			t.box(tape, Vector3(s.half.x * 2.0 + 0.004, s.half.y * 2.0 + 0.004, 0.05), Vector3.ZERO)
		_:
			meshes[key] = Litter.mesh(s, cache)
			return meshes[key]
	if not profile.is_empty():
		_turned(t, main, s.half, profile)
	meshes[key] = t.mesh()
	return meshes[key]


## Turns a profile given in shares of `half`'s radius and full height.
static func _turned(t: ToyMesh, mat: Material, half: Vector3, shares: Array[Vector2]) -> void:
	var profile := PackedVector2Array()
	for p in shares:
		profile.append(Vector2(p.x * half.x, -half.y + p.y * half.y * 2.0))
	t.lathe(mat, profile, Vector3.ZERO, 12)


## The quarter turns that face a chair to the nearest table, 0 facing +z.
static func facing(layout: Layout, s: Solid) -> int:
	if s.kind.id != "cafe_chair":
		return 0
	var best := INF
	var to := Vector3.BACK
	for o in layout.solids:
		if o.kind.id != "cafe_table":
			continue
		var d := o.center - s.center
		d.y = 0.0
		if d.length_squared() < best:
			best = d.length_squared()
			to = d
	return wrapi(roundi((atan2(to.x, to.z) - s.yaw) / (PI * 0.5)), 0, 4)


## What stands over a kiosk or a table.
static func dress(
	node: Node3D, s: Solid, style: BarriStyle, cache: Dictionary[String, Material]
) -> void:
	match s.kind.id:
		"kiosk":
			if _look(s) != "tower":
				Kiosks.roof_over(node, s, _look(s) == "beach", style, cache)
		"cafe_table":
			_parasol(node, s, _look(s) == "beach", cache)


## A round marble top on an iron column and three feet; on the beach a
## slatted wooden one.
static func _table(
	t: ToyMesh, half: Vector3, beach: bool, cache: Dictionary[String, Material]
) -> void:
	var y0 := -half.y
	var r := half.x
	if beach:
		var wood := ToyMesh.paint(cache, "_timber_pale", TIMBER_PALE, 0.82)
		for k in 5:
			var x := (float(k) - 2.0) * (r * 2.0 / 5.0)
			t.box(wood, Vector3(r * 0.4 - 0.012, 0.04, r * 2.0), Vector3(x, half.y - 0.02, 0))
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var foot := Vector3(sx * (r - 0.05), y0 + 0.03, sz * (r - 0.05))
				var head := Vector3(-sx * (r - 0.12), half.y - 0.05, foot.z)
				t.tube(wood, PackedVector3Array([foot, head]), 0.022, 4)
		return
	var iron := ToyMesh.paint(cache, "_pf_iron", IRON, 0.5, 0.35)
	var marble := ToyMesh.paint(cache, "_marble", MARBLE, 0.45)
	t.lathe(
		marble,
		PackedVector2Array(
			[
				Vector2(0, half.y - 0.035),
				Vector2(r - 0.02, half.y - 0.035),
				Vector2(r - 0.005, half.y - 0.02),
				Vector2(r - 0.012, half.y),
				Vector2(0, half.y)
			]
		),
		Vector3.ZERO,
		20
	)
	t.lathe(
		iron,
		PackedVector2Array(
			[
				Vector2(0.09, y0 + 0.1),
				Vector2(0.04, y0 + 0.16),
				Vector2(0.03, y0 + 0.4),
				Vector2(0.05, y0 + 0.43),
				Vector2(0.03, y0 + 0.46),
				Vector2(0.03, half.y - 0.08),
				Vector2(0.14, half.y - 0.035)
			]
		),
		Vector3.ZERO,
		8
	)
	for k in 3:
		var a := TAU * float(k) / 3.0 + 0.3
		var dir := Vector3(sin(a), 0.0, cos(a))
		var foot := dir * (r - 0.09) + Vector3.UP * (y0 + 0.02)
		var knee := dir * 0.13 + Vector3.UP * (y0 + 0.11)
		t.tube(iron, PackedVector3Array([Vector3.UP * (y0 + 0.13), knee, foot]), 0.02)


## A terrace chair: a bent aluminium frame, a woven seat and back in the
## barri's shutter colour.
static func _chair(
	t: ToyMesh,
	half: Vector3,
	face: int,
	beach: bool,
	style: BarriStyle,
	cache: Dictionary[String, Material]
) -> void:
	var rot := Basis(Vector3.UP, PI * 0.5 * float(face))
	var y0 := -half.y
	var frame := ToyMesh.paint(cache, "_chair_frame", ALUMINIUM, 0.35, 0.6)
	var weave := ToyMesh.paint(cache, "_chair_weave", style.shutters[0].lightened(0.12), 0.75)
	if beach:
		frame = ToyMesh.paint(cache, "_timber", TIMBER, 0.85)
		weave = ToyMesh.paint(cache, "_chair_canvas", CREAM, 0.9)
	var w := half.x - 0.03
	var seat := y0 + 0.44
	for sx: float in [-1.0, 1.0]:
		var x := sx * w
		# front leg, arm and back leg in one bent tube
		var pts := PackedVector3Array(
			[
				rot * Vector3(x, y0 + 0.015, w),
				rot * Vector3(x, y0 + 0.64, w - 0.05),
				rot * Vector3(x, y0 + 0.66, -w + 0.06)
			]
		)
		t.tube(frame, pts, 0.014)
		var back := PackedVector3Array(
			[
				rot * Vector3(x * 0.94, y0 + 0.015, -w + 0.02),
				rot * Vector3(x * 0.94, seat, -w + 0.07),
				rot * Vector3(x * 0.94, half.y - 0.02, -w + 0.01)
			]
		)
		t.tube(frame, back, 0.014)
	for k in 5:
		var z := w - 0.05 - float(k) * 0.075
		t.box(weave, Vector3(w * 1.9, 0.022, 0.066), rot * Vector3(0, seat, z), rot)
	for k in 4:
		var y := seat + 0.13 + float(k) * 0.075
		t.box(weave, Vector3(w * 1.86, 0.062, 0.018), rot * Vector3(0, y, -w + 0.045), rot)


## Barcelona's cast bollard: a flared foot, a waist and a ringed head.
## One that rises (docs/specs/pilones.md): a steel tube with two white bands,
## its lit cap left to PilonaView.
static func _pilona(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var steel := ToyMesh.paint(cache, "_pf_pilona", PILONA, 0.4, 0.5)
	var band := ToyMesh.paint(cache, "_pf_pilona_band", BAND, 0.6)
	var r := half.x
	var h := half.y * 2.0
	var last := 0.0
	for cut: Vector2 in [
		Vector2(0.6, 0), Vector2(0.7, 1), Vector2(0.78, 0), Vector2(0.88, 1), Vector2(0.96, 0)
	]:
		var side := PackedVector2Array(
			[Vector2(r, -half.y + last * h), Vector2(r, -half.y + cut.x * h)]
		)
		t.lathe(band if cut.y > 0.0 else steel, side, Vector3.ZERO, 16)
		last = cut.x
	var top := PackedVector2Array(
		[Vector2(r, half.y - 0.04 * h), Vector2(r * 0.9, half.y), Vector2(0.0, half.y)]
	)
	t.lathe(steel, top, Vector3.ZERO, 16)


static func _bollard(
	t: ToyMesh, half: Vector3, style: BarriStyle, cache: Dictionary[String, Material]
) -> void:
	var iron := ToyMesh.paint(cache, "_pf_iron", IRON, 0.5, 0.35)
	var r := half.x
	var h := half.y * 2.0
	var ring := 0.92 if style.lamp == "lantern" else 0.78
	var profile := PackedVector2Array()
	for p: Vector2 in [
		Vector2(1.0, 0.0),
		Vector2(1.0, 0.07),
		Vector2(0.74, 0.12),
		Vector2(0.62, 0.68),
		Vector2(ring, 0.71),
		Vector2(ring, 0.75),
		Vector2(0.6, 0.78),
		Vector2(0.72, 0.85),
		Vector2(0.86, 0.9),
		Vector2(0.7, 0.97),
		Vector2(0.0, 1.0)
	]:
		profile.append(Vector2(p.x * r, -half.y + p.y * h))
	t.lathe(iron, profile, Vector3.ZERO, 12)


static func _hydrant(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var red := ToyMesh.paint(cache, "_hydrant_red", HYDRANT_RED, 0.5)
	var grey := ToyMesh.paint(cache, "_hydrant_grey", CAP_GREY, 0.4, 0.5)
	var r := half.x
	var h := half.y * 2.0
	var profile := PackedVector2Array()
	for p: Vector2 in [
		Vector2(1.0, 0.0),
		Vector2(1.0, 0.08),
		Vector2(0.72, 0.1),
		Vector2(0.72, 0.7),
		Vector2(0.92, 0.72),
		Vector2(0.92, 0.79),
		Vector2(0.7, 0.88),
		Vector2(0.34, 0.95),
		Vector2(0.0, 0.95)
	]:
		profile.append(Vector2(p.x * r, -half.y + p.y * h))
	t.lathe(red, profile, Vector3.ZERO, 12)
	t.cylinder(grey, 0.03, 0.03, h * 0.06, Vector3.UP * (half.y - h * 0.03), 5)
	for a: float in [0.0, PI * 0.5, PI]:
		var rot := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI * 0.5)
		t.cylinder(grey, 0.05, 0.05, 0.04, rot.y * (r - 0.025) + Vector3.UP * h * 0.06, 8, rot)


## A planted bed in a stone kerb. On the beach it is what a dog would dig:
## a heap of damp sand with a bucket and spade left in it.
static func _bed(
	t: ToyMesh, half: Vector3, beach: bool, style: BarriStyle, cache: Dictionary[String, Material]
) -> void:
	var y0 := -half.y
	if beach:
		_sand_heap(t, half, cache)
		return
	var stone := ToyMesh.paint(cache, "_bed_stone", LIMESTONE, 0.92)
	var soil := ToyMesh.paint(cache, "_soil", SOIL, 0.98)
	var h := half.y * 1.3
	for side: float in [-1.0, 1.0]:
		t.box(
			stone, Vector3(half.x * 2.0, h, 0.1), Vector3(0, y0 + h * 0.5, side * (half.z - 0.05))
		)
		t.box(
			stone,
			Vector3(0.1, h, half.z * 2.0 - 0.2),
			Vector3(side * (half.x - 0.05), y0 + h * 0.5, 0)
		)
	t.box(
		soil,
		Vector3(half.x * 2.0 - 0.2, h - 0.03, half.z * 2.0 - 0.2),
		Vector3(0, y0 + h * 0.45, 0)
	)
	var leaf := StreetFurniture.foliage(cache, style.leaf_color.darkened(0.15))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 16:
		var x := rng.randf_range(-half.x + 0.24, half.x - 0.24)
		var z := rng.randf_range(-half.z + 0.24, half.z - 0.24)
		var r := rng.randf_range(0.11, 0.17)
		t.ball(leaf, r, Vector3(x, y0 + h + r * 0.35, z), BUSH, 6)
		var i := (k + int(x > 0.0)) % FLOWERS.size()
		var petal := ToyMesh.paint(cache, "_flower_%d" % i, FLOWERS[i], 0.75)
		for f in 4:
			var a := TAU * float(f) / 4.0 + float(k)
			var at := Vector3(x + sin(a) * r * 0.65, y0 + h + r * 1.05, z + cos(a) * r * 0.65)
			t.ball(petal, 0.035, at, Vector3.ONE, 5)


static func _sand_heap(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var y0 := -half.y
	var sand := ToyMesh.paint(cache, "_wet_sand", WET_SAND, 0.98)
	var h := half.y * 2.0
	var mound := PackedVector2Array(
		[
			Vector2(half.z, 0),
			Vector2(half.z * 0.72, h * 0.4),
			Vector2(half.z * 0.3, h * 0.85),
			Vector2(0, h)
		]
	)
	t.lathe(sand, mound, Vector3(-half.x * 0.42, y0, 0), 11)
	var small := PackedVector2Array(
		[Vector2(half.z * 0.6, 0), Vector2(half.z * 0.4, h * 0.3), Vector2(0, h * 0.5)]
	)
	t.lathe(sand, small, Vector3(half.x * 0.3, y0, half.z * 0.3), 9)
	var bucket := ToyMesh.paint(cache, "_print_2", PRINT[2], 0.7)
	var spade := ToyMesh.paint(cache, "_print_0", PRINT[0], 0.7)
	t.lathe(
		bucket,
		PackedVector2Array(
			[
				Vector2(0, 0),
				Vector2(0.075, 0),
				Vector2(0.1, 0.19),
				Vector2(0.115, 0.2),
				Vector2(0.09, 0.2),
				Vector2(0.07, 0.04),
				Vector2(0, 0.04)
			]
		),
		Vector3(half.x * 0.62, y0, -half.z * 0.35),
		10
	)
	var lean := Basis(Vector3.BACK, 0.35)
	t.box(spade, SPADE, Vector3(half.x * 0.2, y0 + 0.2, -half.z * 0.3), lean)


## Low round water and hillside edges: a stone coping round a pond, an iron
## railing on a balcony, and a swim line of floats where the beach meets
## the sea.
static func _guardrail(
	t: ToyMesh, half: Vector3, look: String, cache: Dictionary[String, Material]
) -> void:
	var y0 := -half.y
	var span := half.x * 2.0
	if look == "kerb":
		var stone := ToyMesh.paint(cache, "_bed_stone", LIMESTONE, 0.92)
		var n := maxi(1, roundi(span / 1.8))
		var step := span / float(n)
		for k in n:
			var x := -half.x + (float(k) + 0.5) * step
			t.box(
				stone,
				Vector3(step - 0.012, half.y * 2.0 - 0.07, half.z * 1.7),
				Vector3(x, -0.035, 0)
			)
			t.box(stone, Vector3(step - 0.012, 0.07, half.z * 2.0), Vector3(x, half.y - 0.035, 0))
		return
	if look == "swim_line":
		_swim_line(t, half, cache)
		return
	var iron := ToyMesh.paint(cache, "_pf_iron", IRON, 0.5, 0.35)
	var posts := maxi(2, roundi(span / RAIL_STEP) + 1)
	for k in posts:
		var x := -half.x + 0.04 + (span - 0.08) * float(k) / float(posts - 1)
		t.box(iron, Vector3(0.05, half.y * 2.0, 0.05), Vector3(x, 0, 0))
	for y: float in [half.y - 0.025, y0 + 0.1]:
		t.box(iron, Vector3(span, 0.045, 0.045), Vector3(0, y, 0))
	var bars := maxi(2, roundi(span / 0.2))
	for k in bars:
		var x := -half.x + (float(k) + 0.5) * span / float(bars)
		t.box(iron, Vector3(0.018, half.y * 2.0 - 0.14, 0.018), Vector3(x, 0.03, 0))


static func _swim_line(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var rope := ToyMesh.paint(cache, "_swim_rope", ROPE_CREAM, 0.9)
	var wood := ToyMesh.paint(cache, "_timber", TIMBER, 0.85)
	var orange := ToyMesh.paint(cache, "_float_orange", FLOAT_ORANGE, 0.5)
	var white := ToyMesh.paint(cache, "_newsprint", CREAM, 0.9)
	var bays := maxi(1, roundi(half.x / FLOAT_STEP))
	var step := half.x * 2.0 / float(bays)
	var r := half.z
	var lie := Basis(Vector3.BACK, PI * 0.5)
	for k in bays:
		var x := -half.x + float(k) * step
		t.cylinder(wood, r * 0.9, r * 0.75, half.y * 2.0, Vector3(x + r, 0, 0), 7)
		var sag := PackedVector3Array()
		for i in 5:
			var f := float(i) / 4.0
			var dip := 4.0 * f * (1.0 - f) * half.y * 0.9
			sag.append(Vector3(x + f * step, half.y - 0.05 - dip, 0))
		t.tube(rope, sag, 0.014, 5)
		for i: int in [1, 2, 3]:
			var mat := white if i == 2 else orange
			t.cylinder(mat, r * 0.95, r * 0.95, 0.2, sag[i], 8, lie)


## A terrace parasol of cloth gores with a cut valance; a straw one on the
## beach. Half the tables have one.
static func _parasol(
	node: Node3D, s: Solid, beach: bool, cache: Dictionary[String, Material]
) -> void:
	var h := absi(s.id.hash())
	if h % 2 != 0:
		return
	var t := ToyMesh.new()
	var top := s.half.y
	var tip := top + 1.95
	var rim := top + 1.5
	var pole := ToyMesh.paint(cache, "_timber", TIMBER, 0.85)
	# its own mesh: the audit measures the canopy's reach apart from the pole
	var stick := ToyMesh.new()
	stick.cylinder(pole, 0.025, 0.022, tip - top, Vector3.UP * (tip + top) * 0.5, 7)
	_hang(node, "ParasolPole", stick.mesh())
	if beach:
		for tier in 3:
			var k := float(tier)
			var straw := ToyMesh.paint(
				cache, "_straw_%d" % (tier % 2), STRAW.lightened(0.1 * float(tier % 2)), 0.98
			)
			var r := PARASOL_R * (1.0 - 0.27 * k)
			var y := rim + 0.17 * k
			for i in 22:
				var a := TAU * float(i) / 22.0
				var rot := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.42)
				var long := r * (0.82 + 0.1 * float((i * 5) % 4) / 3.0)
				t.box(
					straw,
					Vector3(TAU * r / 22.0 * 0.92, 0.025, long),
					rot.z * r * 0.56 + Vector3.UP * (y + 0.26),
					rot
				)
	else:
		var i := h % PARASOLS.size()
		var cloth := ToyMesh.cloth(cache, "_parasol_%d" % i, PARASOLS[i])
		var pale := ToyMesh.cloth(cache, "_awning_b", CREAM)
		for g in GORES:
			var a0 := TAU * float(g) / GORES
			var a1 := TAU * float(g + 1) / GORES
			_gore(t, cloth if g % 2 == 0 else pale, a0, a1, rim, tip)
		t.ball(pole, 0.045, Vector3.UP * (tip + 0.03))
	_hang(node, "Parasol", t.mesh())


static func _hang(node: Node3D, label: String, mesh: Mesh) -> void:
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = mesh
	mi.visibility_range_end = GreyboxBuilder.RANGE_SMALL
	node.add_child(mi)


## One panel of a parasol, sagging a little between its ribs, and its flap.
static func _gore(t: ToyMesh, mat: Material, a0: float, a1: float, rim: float, tip: float) -> void:
	var d0 := Vector3(sin(a0), 0, cos(a0))
	var d1 := Vector3(sin(a1), 0, cos(a1))
	var out := (d0 + d1).normalized()
	var apex := Vector3.UP * tip
	var mid_y := lerpf(rim, tip, 0.62)
	var m0 := d0 * PARASOL_R * 0.5 + Vector3.UP * mid_y
	var m1 := d1 * PARASOL_R * 0.5 + Vector3.UP * mid_y
	var e0 := d0 * PARASOL_R + Vector3.UP * rim
	var e1 := d1 * PARASOL_R + Vector3.UP * rim
	t.sheet(mat, [apex, m0, m1, m1], (out * 0.35 + Vector3.UP).normalized())
	t.sheet(mat, [m0, e0, e1, m1], (out * 0.55 + Vector3.UP).normalized())
	var drop := Vector3.DOWN * 0.1
	var low := (e0 + e1) * 0.5 + Vector3.DOWN * 0.15
	t.sheet(mat, [e0, e0 + drop, low, e1], out)
	t.sheet(mat, [low, e1 + drop, e1, e1], out)
