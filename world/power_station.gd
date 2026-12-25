class_name PowerStation
extends RefCounted
## The closed power station by the beach (docs/specs/sant-adria.md), after the
## real one: three round concrete silos, each split down both sides so the
## rusting floors of its boiler show, a square head jutting out over each
## split, a chimney flaring out of the roof with a thin steel tube on top,
## and one long turbine hall between them and the sea. Everything a hand can
## reach has been sprayed on for years.

const SILO := "works_silo"
const HALL := "works_hall"
const CONCRETE_SHADER := preload("res://world/shaders/works_concrete.gdshader")
const MURAL_SHADER := preload("res://world/shaders/mural.gdshader")
const SAND := Color("#a19484")  # the concrete, warm and gray
const SHADE := Color("#857c70")
const RUST := Color("#83452f")
const OXIDE := Color("#5e3a2c")
const IRON := Color("#5b5f60")
const DARK := Color("#211e1d")
const RED := Color("#b3342c")
const WHITE := Color("#e9e6df")
const TAGGED := 4.0  # m up, what a spray can reaches
const FOOT := 5.4  # m, the ring that closes the split at the bottom
const SPLIT := 4.4  # m, half the width of a silo's split
const SHELL := 1.1  # m thick
const FLOORS := 9
const ROUND := 36
## A head: how far out it reaches, how wide, and from where to where under
## the roof.
const HEAD_OUT := 16.4  # m from the silo's middle
const HEAD_WIDE := 5.6  # m, half
const HEAD_TOP := 2.2  # m under the roof
const HEAD_TALL := 14.0  # m
const FRAME := 1.5  # m, its walls
## The chimney over the roof, the steel tube on it, and its checkers.
const SHAFT := 50.0  # m
const TUBE := 11.0  # m
const CHECKS := 8
const CHECK := 1.3  # m high
const RUNG := Vector3(0.5, 0.9, 0.24)  # m, a slot of the climb
const DOOR := Vector3(1.3, 2.2, 0.5)
const POST := Vector3(0.08, 1.2, 0.08)
const NEXT := 40.0  # m from one silo to the next


static func is_part(id: String) -> bool:
	return id == HALL


static func mesh(s: Solid, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	_hall(t, s, cache)
	return t.mesh()


## One of the three, in its node's frame.
static func silo(t: ToyMesh, s: Solid, cache: Dictionary[String, Material]) -> void:
	var r := s.radius()
	var foot := -s.half.y
	var roof := s.half.y
	var shell := concrete(cache, "silo " + s.id, SAND, TAGGED, Vector3(s.center.x, s.center.z, r))
	var open := asin(SPLIT / r)
	for z: float in [-1.0, 1.0]:
		var out := PackedVector2Array()
		var back := PackedVector2Array()
		var span := PI - open * 2.0
		for k in 19:
			var a := open + span * k / 18.0
			out.append(Vector2(cos(a), z * sin(a)) * r)
			back.append(Vector2(cos(a), z * sin(a)) * (r - SHELL))
		t.curtain(shell, out, Vector2.ZERO, foot, roof)
		t.curtain(shell, back, Vector2.ZERO, foot + FOOT, roof - 1.0, true)
		for x: float in [-1.0, 1.0]:  # the cut edges, a flat meter of concrete
			var edge := Vector3(SHELL + 0.5, roof - foot - FOOT, 0.5)
			var at := Vector3(x * (r - 1.35), (roof + foot + FOOT) * 0.5, z * (SPLIT + 0.1))
			t.box(concrete(cache, "plain", SAND), edge, at)
	# the ring at the foot, and the roof with its rail
	var ring := PackedVector2Array(
		[
			Vector2(r, 0.0),
			Vector2(r, FOOT),
			Vector2(r - SHELL, FOOT),
			Vector2(r - SHELL, FOOT - 1.0)
		]
	)
	t.lathe(shell, ring, Vector3.UP * foot, ROUND)
	var lid := PackedVector2Array(
		[
			Vector2(r, -1.6),
			Vector2(r, 0.0),
			Vector2(r - 0.6, 0.0),
			Vector2(r - 0.6, -0.7),
			Vector2(0.0, -0.7)
		]
	)
	t.lathe(shell, lid, Vector3.UP * roof, ROUND)
	_rail(t, r - 0.35, roof, cache)
	_boiler(t, r, foot, roof, cache)
	for x: float in [-1.0, 1.0]:
		_head(t, x, r, roof, cache)
	_chimney(t, s, roof - 0.7, cache)
	if s.id.ends_with("0"):  # the footbridge across to the next one's head
		_bridge(t, roof - HEAD_TOP - HEAD_TALL + 1.0, cache)


## Concrete: `tagged` m of it sprayed on, round a middle (x, z, radius) when
## it curves, windows where `strips` says (docs of the shader).
static func concrete(
	cache: Dictionary[String, Material],
	key: String,
	col: Color,
	tagged := 0.0,
	about := Vector3.ZERO,
	strips := 0.0
) -> Material:
	var id := "_works %s %s" % [key, col.to_html()]
	if not cache.has(id):
		var m := ShaderMaterial.new()
		m.shader = CONCRETE_SHADER
		m.set_shader_parameter("concrete", col)
		m.set_shader_parameter("tagged", tagged)
		m.set_shader_parameter("about", about)
		m.set_shader_parameter("strips", strips)
		cache[id] = m
	return cache[id]


## A painted wall; every `pick` is another mural.
static func mural(cache: Dictionary[String, Material], pick: int) -> ShaderMaterial:
	var key := "_mural %d" % pick
	if not cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = MURAL_SHADER
		m.set_shader_parameter("seed", float(pick))
		cache[key] = m
	return cache[key]


static func _paint(cache: Dictionary[String, Material], col: Color, metal := 0.0) -> Material:
	return ToyMesh.paint(cache, "_works_%s" % col.to_html(), col, 0.8, metal)


## What the splits show: floors and posts of rusted steel before the dark.
static func _boiler(
	t: ToyMesh, r: float, foot: float, roof: float, cache: Dictionary[String, Material]
) -> void:
	var rust := _paint(cache, RUST)
	var oxide := _paint(cache, OXIDE)
	var low := foot + FOOT
	var high := roof - HEAD_TOP - HEAD_TALL
	var deep := r - 5.2
	var tall := roof - 1.2 - low
	t.box(
		_paint(cache, DARK),
		Vector3(deep * 2.0, tall, SPLIT * 2.0 + 1.0),
		Vector3.UP * (low + tall * 0.5)
	)
	for x: float in [-1.0, 1.0]:
		for k in FLOORS:
			var y := lerpf(low + 0.6, high - 4.0, k / float(FLOORS - 1))
			var jut := 2.3 + 0.9 * fposmod(k * 0.618, 1.0)
			t.box(
				rust if k % 3 else oxide,
				Vector3(jut, 0.28, SPLIT * 1.9),
				Vector3(x * (deep + jut * 0.5), y, 0.0)
			)
			t.box(
				oxide,
				Vector3(0.08, 0.08, SPLIT * 1.8),
				Vector3(x * (deep + jut - 0.1), y + 1.0, 0.0)
			)
		for z: float in [-0.82, -0.28, 0.28, 0.82]:
			var post := Vector3(0.36, high - low, 0.3)
			t.box(oxide, post, Vector3(x * (deep + 1.7), (low + high) * 0.5, z * SPLIT))
		# the red girder and the gray casing under the head
		t.box(rust, Vector3(3.4, 1.9, SPLIT * 2.0), Vector3(x * (deep + 2.4), high - 2.4, 0.0))
		t.box(
			_paint(cache, IRON),
			Vector3(2.6, 3.0, SPLIT * 1.1),
			Vector3(x * (deep + 2.2), high + 0.4, 0.0)
		)


## A square head over a split: four thick slabs round a dark hole, with the
## drum of a fan in it.
static func _head(
	t: ToyMesh, side: float, r: float, roof: float, cache: Dictionary[String, Material]
) -> void:
	var pale := concrete(cache, "plain", SAND)
	var top := roof - HEAD_TOP
	var low := top - HEAD_TALL
	var from := r - 4.6
	var long := HEAD_OUT - from
	var mid := side * (from + long * 0.5)
	t.box(pale, Vector3(long, FRAME, HEAD_WIDE * 2.0), Vector3(mid, top - FRAME * 0.5, 0.0))
	t.box(pale, Vector3(long, FRAME * 2.2, HEAD_WIDE * 2.0), Vector3(mid, low + FRAME * 1.1, 0.0))
	var gap := HEAD_TALL - FRAME * 3.2
	for z: float in [-1.0, 1.0]:
		var wall := Vector3(long, gap + 0.1, FRAME)
		t.box(
			pale, wall, Vector3(mid, low + FRAME * 2.2 + gap * 0.5, z * (HEAD_WIDE - FRAME * 0.5))
		)
	var back := Vector3(0.6, gap, HEAD_WIDE * 2.0 - FRAME)
	t.box(
		_paint(cache, DARK), back, Vector3(side * (from + 1.6), low + FRAME * 2.2 + gap * 0.5, 0.0)
	)
	var turn := Basis(Vector3.RIGHT, PI * 0.5)
	var drum := Vector3(side * (HEAD_OUT - 3.0), low + FRAME * 2.2 + 1.7, 0.6)
	t.cylinder(_paint(cache, RUST), 1.6, 1.6, 2.6, drum, 14, turn)
	t.cylinder(_paint(cache, IRON), 1.7, 1.7, 0.5, drum, 14, turn)
	for y: float in [0.5, 1.0]:
		var bar := Vector3(0.07, 0.07, HEAD_WIDE * 2.0 - FRAME * 2.0)
		t.box(
			_paint(cache, IRON), bar, Vector3(side * (HEAD_OUT - 0.3), low + FRAME * 2.2 + y, 0.0)
		)


## Flaring out of the roof, a ring of dark slots at its neck, then the steel
## tube added years later, checkered red and white at the tip for the planes.
static func _chimney(
	t: ToyMesh, s: Solid, roof: float, cache: Dictionary[String, Material]
) -> void:
	var key := "shaft " + s.id
	var pale := concrete(cache, key, SAND, 0.0, Vector3(s.center.x, s.center.z, 4.0))
	var shaft := PackedVector2Array()
	for k in 9:
		var f := k / 8.0
		shaft.append(Vector2(2.35 + 3.3 * pow(1.0 - f, 1.9), SHAFT * f))
	shaft.append(Vector2(2.7, SHAFT + 0.1))
	shaft.append(Vector2(2.7, SHAFT + 3.4))
	shaft.append(Vector2(1.5, SHAFT + 3.4))
	t.lathe(pale, shaft, Vector3.UP * roof, 24)
	var dark := _paint(cache, DARK)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var at := Vector3(sin(a) * 2.62, roof + SHAFT + 1.7, cos(a) * 2.62)
		t.box(dark, Vector3(0.55, 1.5, 0.3), at, Basis(Vector3.UP, a))  # coord-ok: a size
	var tip := roof + SHAFT + 3.4
	t.cylinder(
		concrete(cache, "tube", SHADE), 1.62, 1.62, TUBE, Vector3.UP * (tip + TUBE * 0.5), 18
	)
	for row in 2:
		for k in CHECKS:
			var arc := PackedVector2Array()
			for j in 4:
				var a := TAU * (k + j / 3.0) / CHECKS
				arc.append(Vector2(sin(a), cos(a)) * 1.74)
			var low := tip + TUBE + (row - 2) * CHECK
			var col := RED if (k + row) % 2 == 0 else WHITE
			t.curtain(_paint(cache, col), arc, Vector2.ZERO, low, low + CHECK)
	var lip := PackedVector2Array(
		[Vector2(1.74, 0.0), Vector2(1.2, 0.02), Vector2(1.2, -1.0), Vector2(0.0, -1.0)]
	)
	t.lathe(dark, lip, Vector3.UP * (tip + TUBE), 18)
	# the climb: rungs of a ladder up the shaft, and a door at its foot
	for k in 26:
		var f := (k + 0.5) / 26.0
		var out := 2.35 + 3.3 * pow(1.0 - f, 1.9)
		t.box(dark, RUNG, Vector3(0.0, roof + SHAFT * f, out - 0.02))
	t.box(dark, DOOR, Vector3(2.6, roof + 1.8, 4.55), Basis(Vector3.UP, 0.52))


static func _rail(t: ToyMesh, r: float, roof: float, cache: Dictionary[String, Material]) -> void:
	var iron := _paint(cache, IRON)
	for k in 24:
		var a := TAU * k / 24.0
		t.box(iron, POST, Vector3(sin(a) * r, roof + 0.6, cos(a) * r))
	for y: float in [0.65, 1.2]:
		var hoop := PackedVector2Array(
			[Vector2(r - 0.04, 0.0), Vector2(r + 0.04, 0.0), Vector2(r, 0.07)]
		)
		t.lathe(iron, hoop, Vector3.UP * (roof + y), 24)


## A lattice footbridge from one silo's head to the next's.
static func _bridge(t: ToyMesh, y: float, cache: Dictionary[String, Material]) -> void:
	var iron := _paint(cache, IRON)
	var from := HEAD_OUT - 0.4
	var to := NEXT - HEAD_OUT + 0.4
	var span := to - from
	for z: float in [-0.7, 0.7]:
		for up: float in [0.0, 1.5]:
			t.box(iron, Vector3(span, 0.16, 0.16), Vector3((from + to) * 0.5, y + up, z))
		var bays := 6
		for k in bays:
			var x := from + span * (k + 0.5) / bays
			var lean := atan2(1.5, span / bays) * (1.0 if k % 2 else -1.0)
			var brace := Vector3(Vector2(span / bays, 1.5).length(), 0.1, 0.1)
			t.box(iron, brace, Vector3(x, y + 0.75, z), Basis(Vector3.BACK, lean))
	t.box(_paint(cache, RUST), Vector3(span, 0.08, 1.4), Vector3((from + to) * 0.5, y, 0.0))


## The turbine hall: cast in long boards between flat piers, a strip of barred
## windows under the roof and another at the first floor, some of them bricked.
static func _hall(t: ToyMesh, s: Solid, cache: Dictionary[String, Material]) -> void:
	var body := s.half * 2.0
	var skin := concrete(cache, "hall", SAND, TAGGED, Vector3.ZERO, s.top())
	t.box(skin, body, Vector3.ZERO)
	var pale := concrete(cache, "plain", SAND)
	var piers := roundi(body.x / 8.0)
	for k in piers + 1:
		var x := (k / float(piers) * 2.0 - 1.0) * (s.half.x - 0.3)
		var pier := Vector3(0.5, body.y - TAGGED - 0.6, body.z + 0.36)
		t.box(pale, pier, Vector3(x, (TAGGED + 0.6) * 0.5, 0.0))
	t.box(pale, Vector3(body.x + 0.4, 0.5, body.z + 0.4), Vector3.UP * (s.half.y - 0.1))
	var iron := _paint(cache, IRON)
	for k in 7:
		var x := (k / 6.0 * 2.0 - 1.0) * s.half.x * 0.86
		t.cylinder(iron, 0.7, 0.7, 1.5, Vector3(x, s.half.y + 0.8, s.half.z * 0.3), 10)
	for x: float in [-0.55, 0.1, 0.62]:
		var hut := Vector3(5.0, 2.4, 5.0)  # coord-ok: a size
		t.box(pale, hut, Vector3(x * s.half.x, s.half.y + 1.2, -s.half.z * 0.3))
