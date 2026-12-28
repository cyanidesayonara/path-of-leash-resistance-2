class_name TownSquares
extends RefCounted
## What stands on Badalona's squares and in its park (docs/specs/badalona.md):
## basketball hoops with the court's lines between them, the sign and the gate of
## the metro, and from Can Solei, after the portfolio walk's, which were drawn
## from photos: the clock tower and the pond with its brick castle. A solid's
## mesh stays inside its collider; what overhangs is over a head or out on the
## water.

const KINDS: Array[String] = [
	"hoop",
	"metro_sign",
	"metro_gate",
	"park_clock",
	"park_pond",
	"round_bed",
	"play_tower",
	"spring_rider"
]
const STEEL := Color("#4a5057")
const FRAME := Color("#2c333c")
const PAINT := Color("#eef0ec")
const RIM := Color("#d4582a")
const KEY := Color("#c8693f")
const PURPLE := Color("#8e3f97")
const LIT := Color("#f2d9a0")
const STONE := Color("#d9d0bf")
const BRICK := Color("#94503a")
const WOOD := Color("#6b3a26")
const DARK := Color("#3a241c")
const DIAL := Color("#f4f3ec")
const GILT := Color("#b08a4a")
const SCALE := Color("#5e4436")
const ROCK := Color("#94907f")
const POOL := Color("#4c7f7a")
const REED := Color("#7c9352")
const RIM_Y := 3.05  # m
const RIM_R := 0.24
const REACH := 1.25  # m, the board in front of its post
const BOARD := Vector3(1.8, 1.05, 0.05)
const COURT := Vector2(18.0, 13.0)  # m, from post to post and across
const LINE := 0.06
const FLAT := 0.012  # m, paint on the ground
const LOW := 3.9  # m, the clock tower's stone floor
const HIGH := 2.5  # m, its brick one
const LAMP := Vector3(2.6, 0.5, 0.05)
const CASTLE := 1.9  # m, half its foot
const KEEP := 4.4  # m high


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	var key := "squares %s" % s.kind.id
	if meshes.has(key):
		return meshes[key]
	var t := _toy(s)
	var steel := ToyMesh.paint(cache, "_sq_steel", STEEL, 0.5, 0.4)
	match s.kind.id:
		"hoop":
			t.cylinder(steel, 0.11, 0.11, 0.1, Vector3.UP * 0.05, 12)
			t.cylinder(steel, 0.095, 0.085, s.half.y * 2.0, Vector3.UP * s.half.y, 12)
		"metro_sign":
			var frame := ToyMesh.paint(cache, "_sq_frame", FRAME, 0.5, 0.4)
			t.cylinder(frame, 0.08, 0.08, 0.08, Vector3.UP * 0.04, 10)
			t.cylinder(frame, 0.06, 0.06, s.half.y * 2.0, Vector3.UP * s.half.y, 10)
		"metro_gate":
			meshes[key] = _gate(t, s, cache)
			return meshes[key]
		"park_clock":
			_tower(t, s.half, cache)
		"park_pond":
			_pond(t, s, cache)
		_:
			Playground.build(t, s, cache)
	meshes[key] = t.mesh()
	return meshes[key]


static func dress(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var t := _toy(s)
	var over: ArrayMesh
	match s.kind.id:
		"hoop":
			var level := t.frame
			t.frame = level * Transform3D(_faces(s), Vector3.ZERO)
			_basket(t, cache)
			over = t.mesh()
			if s.variant == "east":  # apart: it is ground, not something to walk into
				var lines := _toy(s)
				lines.frame = t.frame
				_court(lines, cache)
				_part(node, "Court", lines.mesh())
		"metro_sign":
			over = _metro(t, s, cache)
		"park_clock":
			_roof(t, s.half, cache)
			over = t.mesh()
		_:
			_castle(t, cache)
			over = t.mesh()
	_part(node, "Over", over)


static func _part(node: Node3D, named: String, mesh: Mesh) -> void:
	var mi := MeshInstance3D.new()
	mi.name = named
	mi.mesh = mesh
	mi.visibility_range_end = GreyboxBuilder.RANGE_LARGE
	node.add_child(mi)


## Which way a hoop looks: a post has no yaw of its own.
static func _faces(s: Solid) -> Basis:
	return Basis(Vector3.UP, PI * 0.5 if s.variant == "east" else -PI * 0.5)


static func _toy(s: Solid) -> ToyMesh:
	var t := ToyMesh.new()
	t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
	return t


## The arm, the board, the ring and its net, out in front (+z) of the post.
static func _basket(t: ToyMesh, cache: Dictionary[String, Material]) -> void:
	var steel := ToyMesh.paint(cache, "_sq_steel", STEEL, 0.5, 0.4)
	var white := ToyMesh.paint(cache, "_sq_paint", PAINT, 0.7)
	var rim := ToyMesh.paint(cache, "_sq_rim", RIM, 0.5)
	for y: float in [RIM_Y + 0.62, RIM_Y + 0.14]:
		var arm := PackedVector3Array([Vector3(0.0, 3.3, 0.0), Vector3(0.0, y, REACH - 0.03)])  # coord-ok
		t.tube(steel, arm, 0.045, 6)
	t.box(white, BOARD, Vector3(0.0, RIM_Y + 0.38, REACH))
	for side: float in [-1.0, 1.0]:
		var edge := Vector3(side * 0.3, RIM_Y + 0.36, REACH + 0.035)
		t.box(rim, Vector3(0.05, 0.46, 0.02), edge)  # coord-ok
	for y: float in [0.14, 0.58]:
		t.box(rim, Vector3(0.6, 0.05, 0.02), Vector3(0.0, RIM_Y + y, REACH + 0.035))  # coord-ok
	var hub := Vector3(0.0, RIM_Y, REACH + 0.14 + RIM_R)
	var ring := PackedVector3Array()
	for k in 17:
		var a := TAU * k / 16.0
		ring.append(hub + Vector3(cos(a), 0.0, sin(a)) * RIM_R)
	t.tube(rim, ring, 0.018, 6)
	for k in 10:
		var a := TAU * k / 10.0
		var b := a + 0.6
		var low := hub + Vector3(cos(b) * 0.55, -1.7, sin(b) * 0.55) * RIM_R
		var from := hub + Vector3(cos(a), 0.0, sin(a)) * RIM_R
		t.tube(white, PackedVector3Array([from, low]), 0.007, 3)


## The lines from this hoop to the other one, painted on the ground.
static func _court(t: ToyMesh, cache: Dictionary[String, Material]) -> void:
	var white := ToyMesh.paint(cache, "_sq_paint", PAINT, 0.7)
	var key := ToyMesh.paint(cache, "_sq_key", KEY, 0.85)
	var half := COURT * 0.5
	var mid := Vector3(0.0, FLAT, half.x)
	for side: float in [-1.0, 1.0]:
		t.box(white, Vector3(LINE, FLAT, COURT.x), mid + Vector3.RIGHT * side * half.y)
		var end := mid + Vector3.BACK * side * half.x
		t.box(white, Vector3(COURT.y, FLAT, LINE), end)
		t.box(key, Vector3(3.6, FLAT * 0.6, 4.6), end - Vector3.BACK * side * 2.3)
		for edge: float in [-1.8, 1.8]:
			var rail := end + Vector3(edge, 0.0, -side * 2.3)
			t.box(white, Vector3(LINE, FLAT, 4.6), rail)
		var free := end - Vector3.BACK * side * 4.6
		t.box(white, Vector3(3.6, FLAT, LINE), free)
		_ring(t, white, free, 1.8)
		_ring(t, white, end - Vector3.BACK * side * 1.5, 5.6, side)
	t.box(white, Vector3(COURT.y, FLAT, LINE), mid)
	_ring(t, white, mid, 1.8)


## A painted circle, or the half of it toward the middle of the court.
static func _ring(t: ToyMesh, mat: Material, at: Vector3, r: float, half := 0.0) -> void:
	var parts := 32
	for k in parts:
		var a := TAU * (k + 0.5) / parts
		if half != 0.0 and sin(a) * half > 0.0:
			continue
		var way := Vector3(cos(a), 0.0, sin(a))
		var wide := TAU * r / parts + LINE * 0.3
		t.box(mat, Vector3(LINE, FLAT, wide), at + way * r, Basis(Vector3.UP, -a))


## The metro's sign: the line's color, and the word lit under it.
static func _metro(t: ToyMesh, s: Solid, cache: Dictionary[String, Material]) -> ArrayMesh:
	var purple := ToyMesh.paint(cache, "_sq_purple", PURPLE, 0.5)
	var frame := ToyMesh.paint(cache, "_sq_frame", FRAME, 0.5, 0.4)
	var top := s.half.y * 2.0
	t.box(purple, Vector3(0.7, 0.7, 0.14), Vector3(0.0, top + 0.35, 0.0))  # coord-ok
	t.box(frame, Vector3(1.3, 0.34, 0.12), Vector3(0.0, top - 0.22, 0.0))  # coord-ok
	var out := t.mesh()
	var white := ToyMesh.paint(cache, "_sq_paint", PAINT, 0.7)
	for side: float in [0.0, PI]:
		var face := t.frame * Transform3D(Basis(Vector3.UP, side), Vector3.ZERO)
		var low := Vector3(0.0, top - 0.31, 0.06)
		Lettering.onto(out, "METRO", 0.18, 0.02, face.translated_local(low), white)
		var high := Vector3(0.0, top + 0.16, 0.07)
		Lettering.onto(out, "L2", 0.38, 0.02, face.translated_local(high), white)
	return out


## At the foot of the steps: the light of the hall behind a rolling grille.
static func _gate(t: ToyMesh, s: Solid, cache: Dictionary[String, Material]) -> ArrayMesh:
	var frame := ToyMesh.paint(cache, "_sq_frame", FRAME, 0.5, 0.4)
	var lit := ToyMesh.paint(cache, "_sq_lit", LIT, 0.8)
	var tall := s.half.y * 2.0
	t.box(lit, Vector3(s.half.x * 2.0, tall, 0.08), Vector3(0.0, tall * 0.5, -0.07))
	for side: float in [-1.0, 1.0]:
		t.box(frame, Vector3(0.14, tall, 0.2), Vector3(side * (s.half.x - 0.07), tall * 0.5, 0.0))
	var bars := 13
	for k in bars:
		var x := (s.half.x - 0.2) * (k * 2.0 / (bars - 1) - 1.0)
		t.box(frame, Vector3(0.03, 2.0, 0.03), Vector3(x, 1.0, 0.04))  # coord-ok
	for y: float in [0.1, 0.55, 1.0, 1.45, 1.9]:
		t.box(frame, Vector3(s.half.x * 1.9, 0.03, 0.03), Vector3(0.0, y, 0.05))
	var over := Vector3(0.0, 2.3, 0.02)  # coord-ok
	t.box(ToyMesh.paint(cache, "_sq_purple", PURPLE, 0.5), LAMP, over)
	var out := t.mesh()
	var white := ToyMesh.paint(cache, "_sq_paint", PAINT, 0.7)
	var at := t.frame.translated_local(Vector3(0.0, 2.17, 0.045))  # coord-ok
	Lettering.onto(out, "METRO", 0.26, 0.02, at, white)
	return out


## The clock tower of 1883: stone with brick panels and a tall door below, brick
## in a timber frame above.
static func _tower(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.paint(cache, "_sq_stone", STONE, 0.9)
	var brick := StationHouse.paint(cache, "_sq_brick", BRICK)
	var wood := ToyMesh.paint(cache, "_sq_wood", WOOD, 0.6)
	var dark := ToyMesh.paint(cache, "_sq_dark", DARK, 0.6)
	var wide := half.x * 2.0
	var body := wide - 0.3
	t.box(stone, Vector3(wide, 0.16, wide), Vector3.UP * 0.08)
	t.box(stone, Vector3(body + 0.16, 0.5, body + 0.16), Vector3.UP * 0.4)
	t.box(brick, Vector3(body, LOW, body), Vector3.UP * LOW * 0.5)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			for k in 9:
				var w := 0.58 if k % 2 == 0 else 0.44
				var out := body * 0.5 + 0.05 - w * 0.5
				t.box(stone, Vector3(w, 0.27, w), Vector3(x * out, 0.79 + k * 0.29, z * out))
	t.box(stone, Vector3(body + 0.1, 0.5, body + 0.1), Vector3.UP * (LOW - 0.36))
	for k in 3:
		var over: float = [0.12, 0.28, 0.2][k]
		t.box(stone, Vector3(body + over, 0.12, body + over), Vector3.UP * (LOW - 0.06 + k * 0.12))
	var upper := body - 0.55
	var foot := LOW + 0.3
	t.box(brick, Vector3(upper, HIGH, upper), Vector3.UP * (foot + HIGH * 0.5))
	var level := t.frame
	for turn in 4:
		t.frame = level * Transform3D(Basis(Vector3.UP, turn * PI * 0.5), Vector3.ZERO)
		for x: float in [-upper * 0.5 + 0.07, -0.6, 0.6, upper * 0.5 - 0.07]:
			var post := Vector3(x, foot + HIGH * 0.5, upper * 0.5 + 0.03)
			t.box(wood, Vector3(0.15, HIGH, 0.1), post)
		if turn % 2 == 1:
			var glass := Vector3(0.0, foot + 1.35, upper * 0.5 + 0.02)
			t.box(dark, Vector3(0.6, 1.1, 0.06), glass)  # coord-ok
			t.box(dark, Vector3(0.6, 1.1, 0.06), Vector3(0.0, 1.95, body * 0.5 + 0.02))  # coord-ok
			continue
		_face(t, foot, upper * 0.5 + 0.03, cache)
		var d := body * 0.5
		var lying := Basis(Vector3.RIGHT, PI * 0.5)
		t.box(stone, Vector3(1.44, 2.2, 0.1), Vector3(0.0, 1.1, d + 0.04))  # coord-ok
		t.cylinder(stone, 0.72, 0.72, 0.1, Vector3(0.0, 2.2, d + 0.04), 24, lying)
		t.box(wood, Vector3(1.0, 2.1, 0.1), Vector3(0.0, 1.13, d + 0.07))  # coord-ok
		t.cylinder(dark, 0.5, 0.5, 0.1, Vector3(0.0, 2.2, d + 0.07), 24, lying)
		t.box(dark, Vector3(0.03, 2.1, 0.02), Vector3(0.0, 1.13, d + 0.125))  # coord-ok
	t.frame = level


## The tall panel on the front: the clock, two small dials and the night sky.
static func _face(t: ToyMesh, foot: float, d: float, cache: Dictionary[String, Material]) -> void:
	var dark := ToyMesh.paint(cache, "_sq_dark", DARK, 0.6)
	var dial := ToyMesh.paint(cache, "_sq_dial", DIAL, 0.5)
	var gilt := ToyMesh.paint(cache, "_sq_gilt", GILT, 0.5, 0.2)
	var lying := Basis(Vector3.RIGHT, PI * 0.5)
	t.box(gilt, Vector3(1.04, HIGH - 0.1, 0.06), Vector3(0.0, foot + HIGH * 0.5, d))
	var clock := Vector3(0.0, foot + 1.72, d + 0.04)
	t.cylinder(dark, 0.46, 0.46, 0.08, clock, 28, lying)
	t.cylinder(dial, 0.39, 0.39, 0.1, clock, 28, lying)
	for hand: Vector2 in [Vector2(0.2, 1.0), Vector2(0.32, -1.1)]:
		var turned := Basis(Vector3.BACK, hand.y)
		var mid := clock + Vector3.BACK * 0.055 + turned * Vector3.UP * hand.x * 0.5
		t.box(dark, Vector3(0.035, hand.x, 0.015), mid, turned)
	for side: float in [-0.27, 0.27]:
		t.cylinder(dial, 0.12, 0.12, 0.06, clock + Vector3(side, -0.66, 0.0), 16, lying)
	t.box(dark, Vector3(0.74, 0.5, 0.06), Vector3(0.0, foot + 0.5, d + 0.02))  # coord-ok


## A steep scaled roof with a square weather dial in front.
static func _roof(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var wood := ToyMesh.paint(cache, "_sq_wood", WOOD, 0.6)
	var dark := ToyMesh.paint(cache, "_sq_dark", DARK, 0.6)
	var scale := ToyMesh.paint(cache, "_sq_scale", SCALE, 0.9)
	var foot := LOW + 0.3 + HIGH
	var wide := half.x * 2.0 - 0.45
	t.box(wood, Vector3(wide, 0.16, wide), Vector3.UP * (foot + 0.06))
	var steps := 9
	for k in steps:
		var w := lerpf(wide - 0.1, wide * 0.55, float(k) / (steps - 1))
		t.box(scale, Vector3(w, 0.18, w), Vector3.UP * (foot + 0.22 + k * 0.17))
	t.box(dark, Vector3(wide * 0.6, 0.12, wide * 0.6), Vector3.UP * (foot + 1.76))
	for side: float in [-1.0, 1.0]:
		var at := Vector3(0.0, foot + 0.66, side * (wide * 0.5 - 0.35))
		t.box(wood, Vector3(1.0, 1.0, 0.7), at)  # coord-ok
		t.box(ToyMesh.paint(cache, "_sq_dial", DIAL, 0.5), Vector3(0.66, 0.66, 0.74), at)  # coord-ok
		t.box(dark, Vector3(1.24, 0.1, 0.9), at + Vector3.UP * 0.54)  # coord-ok
	t.cylinder(dark, 0.02, 0.03, 1.1, Vector3.UP * (foot + 2.3), 6)
	t.box(dark, Vector3(0.6, 0.04, 0.03), Vector3.UP * (foot + 2.6))  # coord-ok


## The pond: a rim of rocks round still water, reeds and lilies.
static func _pond(t: ToyMesh, s: Solid, cache: Dictionary[String, Material]) -> void:
	var rock := ToyMesh.paint(cache, "_sq_rock", ROCK, 0.95)
	var reed := ToyMesh.paint(cache, "_sq_reed", REED, 0.9)
	var r := s.radius()
	t.cylinder(
		ToyMesh.paint(cache, "_sq_pool", POOL, 0.06, 0.1),
		r - 0.3,
		r - 0.3,
		0.3,
		Vector3.UP * 0.15,
		40
	)
	var stones := 44
	for k in stones:
		var a := TAU * k / stones
		var big := 0.34 + 0.12 * absf(sin(k * 2.3))
		var at := Vector3(cos(a), 0.0, sin(a)) * (r - big - 0.02) + Vector3.UP * 0.18
		t.ball(rock, big, at, Vector3(1.0 + 0.2 * sin(k * 1.3), 0.75 + 0.2 * sin(k * 3.7), 1.0), 6)
	for k in 26:
		var a := 0.5 + k * 0.09 + (PI if k % 2 == 0 else 0.0)
		var at := Vector3(cos(a), 0.0, sin(a)) * (r - 1.1 - 0.3 * absf(sin(k * 1.7)))
		var tall := 0.42 + 0.14 * absf(sin(k * 3.1))
		t.cylinder(reed, 0.025, 0.045, tall, at + Vector3.UP * tall * 0.5, 5)
	for k in 14:
		var a := k * 2.4
		var at := (
			Vector3(cos(a), 0.0, sin(a)) * (3.0 + 2.2 * absf(sin(k * 1.9))) + Vector3.UP * 0.31
		)
		t.cylinder(reed, 0.28, 0.28, 0.02, at, 9)


## The castle in the pond: a square brick keep that leans in a little, on a foot of
## stone, with battlements and a turret.
static func _castle(t: ToyMesh, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.paint(cache, "_sq_stone", STONE, 0.9)
	var brick := StationHouse.paint(cache, "_sq_brick", BRICK)
	var dark := ToyMesh.paint(cache, "_sq_dark", DARK, 0.6)
	t.box(stone, Vector3(CASTLE * 2.0, 1.0, CASTLE * 2.0), Vector3.UP * 0.6)
	var wide := CASTLE * 2.0 - 0.5
	t.box(brick, Vector3(wide, KEEP, wide), Vector3.UP * (1.0 + KEEP * 0.5))
	var top := 1.0 + KEEP
	t.box(stone, Vector3(wide + 0.4, 0.3, wide + 0.4), Vector3.UP * top)
	var level := t.frame
	for turn in 4:
		t.frame = level * Transform3D(Basis(Vector3.UP, turn * PI * 0.5), Vector3.ZERO)
		var d := wide * 0.5
		for k in 5:
			var x := (k - 2) * (wide + 0.1) * 0.24
			t.box(brick, Vector3(0.42, 0.55, 0.3), Vector3(x, top + 0.4, d + 0.02))  # coord-ok
		t.box(stone, Vector3(0.9, 1.5, 0.1), Vector3(0.0, 3.2, d + 0.01))  # coord-ok
		t.box(dark, Vector3(0.56, 1.2, 0.1), Vector3(0.0, 3.2, d + 0.03))  # coord-ok
		t.box(stone, Vector3(wide + 0.1, 0.16, 0.12), Vector3(0.0, 2.1, d + 0.01))
	t.frame = level
	var corner := Vector3(wide * 0.32, top, wide * 0.32)
	t.cylinder(brick, 0.62, 0.62, 1.9, corner + Vector3.UP * 0.95, 14)
	t.cylinder(stone, 0.72, 0.72, 0.2, corner + Vector3.UP * 1.9, 14)
	t.cylinder(
		ToyMesh.paint(cache, "_sq_scale", SCALE, 0.9),
		0.74,
		0.03,
		1.1,
		corner + Vector3.UP * 2.5,
		14
	)
