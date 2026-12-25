class_name FairFurniture
extends RefCounted
## Tibidabo's own things (docs/specs/tibidabo.md): balustrade, fence, the
## carousel, the cotton candy cart, the viewfinders, the funicular's signal and
## the funfair's striped posts with the marquee between two of them. Like
## PlazaFurniture: a solid's one mesh stays inside its collider, and what
## overhangs is above a standing human. What turns or flashes is FairLife's.

const RED := Color("#b8453a")
const CREAM := Color("#eaddc2")
const TEAL := Color("#3f8a8c")
const GOLD := Color("#c99a3f")
const BRASS := Color("#b08a45")
const STONE := Color("#cdc3b0")
const PINK := Color("#eda3bf")
const SKY := Color("#a8cfe0")
const STEEL := Color("#46606c")
const IRON := Color("#262c30")
const WOOD := Color("#8d6a45")
const MIRROR := Color("#b9ccd2")

const KINDS: Array[String] = [
	"balustrade", "rail_fence", "carousel", "candy_cart", "viewfinder", "rail_signal", "fair_post"
]
const GATE := "fair_gate_l"  # the marquee hangs from this post to its twin
const GATE_TWIN := "fair_gate_r"
## The funfair's name: a pun on gos, dog. No real park's (docs/WORLD_MAP.md).
const GATE_NAME := "TIBIGÓS"
const BALUSTER_STEP := 0.42  # m
const PIER_STEP := 4.6  # m between a balustrade's square piers
const FLAG: Array[float] = [0.62, 0.52, 0.44, 0.36]  # m up its pole, hoist and fly
const FLAG_LONG := 0.42  # m
const CART_SPOKE := Vector3(0.27, 0, 0)
const CART_TYRE := Vector3(0.28, 0, 0)
const CART_LEG := Vector3(0.05, 0.36, 0.05)
const FLOSS := Vector3(1.0, 1.25, 1.0)
const FLOSS_TOP := Vector3(0.04, 0.08, 0.03)
const FINDER_BOX := Vector3(0.18, 0.12, 0.16)
const FINDER_HEAD := Vector3(0.33, 0.2, 0.3)
const FINDER_LID := Vector3(0.24, 0.06, 0.24)
const LAMP_BOX := Vector3(0.26, 0.54, 0.16)
const PARASOL := 1.95  # m from the cart's top to its parasol's
const FENCE := Color("#2f4a3e")
const FENCE_STEP := 2.2  # m between the track fence's posts
const DECK := 0.32  # m, the carousel's floor above the ground
const DRUM := 0.95  # m, its middle's radius
const EAVE := 3.25  # m above the ground, the canopy's rim
const GORES := 18


## The one mesh for `s`, in its node's frame; null for another's kind.
static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	var key := "fair %s %.2f %.2f" % [s.kind.id, s.half.x, s.half.y]
	if not meshes.has(key):
		var t := ToyMesh.new()
		match s.kind.id:
			"balustrade":
				_balustrade(t, s.half, cache)
			"rail_fence":
				_fence(t, s.half, cache)
			"carousel":
				_carousel(t, s.half, cache)
			"candy_cart":
				_cart(t, s.half, cache)
			"viewfinder":
				_viewfinder(t, s.half, cache)
			"rail_signal":
				_signal(t, s.half, cache)
			"fair_post":
				_post(t, s.half, cache)
		meshes[key] = t.mesh()
	return meshes[key]


## What stands over a solid's box. What is wider than it is a part of its
## own, above anybody's head (LayoutAudit).
static func dress(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var t := ToyMesh.new()
	if s.kind.id == "carousel":
		_canopy(t, s.half, cache)
	else:
		_floss(t, s.half, cache)
		var over := ToyMesh.new()
		_parasol(over, s.half, cache)
		_hang(node, "Parasol", over)
	_hang(node, "Top", t)


static func _hang(node: Node3D, label: String, t: ToyMesh) -> void:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = t.mesh()
	part.visibility_range_end = GreyboxBuilder.RANGE_LARGE
	node.add_child(part)


## The marquee over the funfair's gate, from one post to the other: a board
## with the name and a row of bulbs round it. Built last, once both posts are.
static func add_marquee(root: Node3D, layout: Layout) -> void:
	var a := layout.solid(GATE)
	var b := layout.solid(GATE_TWIN)
	if a == null or b == null:
		return
	var span := Vector2(a.center.x, a.center.z).distance_to(Vector2(b.center.x, b.center.z))
	var cache: Dictionary[String, Material] = {}
	var red := ToyMesh.paint(cache, "_fair_red", RED, 0.55)
	var cream := ToyMesh.paint(cache, "_fair_cream", CREAM, 0.6)
	var t := ToyMesh.new()
	t.box(cream, Vector3(span + 0.5, 1.02, 0.16), Vector3.ZERO)
	t.box(red, Vector3(span + 0.32, 0.84, 0.2), Vector3.ZERO)
	var arc := PackedVector3Array()
	for k in 13:
		var f := float(k) / 12.0
		arc.append(Vector3((f - 0.5) * span * 0.72, 0.5 + sin(PI * f) * 0.75, 0.0))
	t.tube(cream, arc, 0.07)
	var bulb := bulb_material(cache)
	var n := roundi((span + 0.4) / 0.3)
	for k in n + 1:
		var x := (float(k) / n - 0.5) * (span + 0.4)
		for y: float in [-0.46, 0.46]:
			for z: float in [-0.1, 0.1]:
				t.ball(bulb, 0.045, Vector3(x, y, z), Vector3.ONE, 6)
	for k in range(1, 12):
		t.ball(bulb, 0.05, arc[k] + Vector3.UP * 0.09, Vector3.ONE, 6)
	var board := MeshInstance3D.new()
	board.name = "Marquee"
	board.mesh = t.mesh()
	var mid := (a.center + b.center) * 0.5
	board.position = Vector3(mid.x, a.top() - 0.35, mid.z)
	board.rotation.y = -atan2(b.center.z - a.center.z, b.center.x - a.center.x)
	root.add_child(board)
	for side: float in [-1.0, 1.0]:
		var text := Label3D.new()
		var face := FontVariation.new()
		face.base_font = ThemeDB.fallback_font
		face.variation_embolden = 1.0
		text.font = face
		text.text = GATE_NAME
		text.font_size = 160
		text.outline_size = 0
		text.pixel_size = 0.0042
		text.modulate = CREAM
		text.shaded = true
		text.double_sided = false
		text.position = Vector3(0.0, 0.0, side * 0.112)
		text.rotation.y = 0.0 if side > 0.0 else PI
		text.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		board.add_child(text)


## A warm bulb, brighter at golden hour (BarcelonaDressing.set_evening).
static func bulb_material(cache: Dictionary[String, Material]) -> Material:
	if not cache.has("_fair_bulb"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("#fff0cc")
		m.emission_enabled = true
		m.emission = Color("#ffcf7a")
		m.emission_energy_multiplier = 0.7
		cache["_fair_bulb"] = m
	return cache["_fair_bulb"]


## Turned stone balusters between square piers, a plinth under them and a
## coping on top.
static func _balustrade(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.paint(cache, "_fair_stone", STONE, 0.92)
	var worn := ToyMesh.paint(cache, "_fair_stone_worn", STONE.darkened(0.08), 0.94)
	var span := half.x * 2.0
	var wide := half.z * 2.0
	var tall := half.y * 2.0
	t.box(worn, Vector3(span, 0.16, wide), Vector3(0, -half.y + 0.08, 0))
	t.box(stone, Vector3(span, 0.12, wide), Vector3(0, half.y - 0.06, 0))
	var bays := maxi(1, roundi(span / PIER_STEP))
	var bay := span / bays
	for k in bays + 1:
		var x := clampf(-half.x + bay * k, -half.x + 0.16, half.x - 0.16)
		t.box(stone, Vector3(0.32, tall - 0.24, wide * 0.94), Vector3(x, 0.02, 0))
	var lo := -half.y + 0.16
	var hi := half.y - 0.12
	var r := minf(0.085, half.z * 0.5)
	var profile := PackedVector2Array(
		[
			Vector2(r * 0.8, lo),
			Vector2(r * 0.55, lerpf(lo, hi, 0.12)),
			Vector2(r, lerpf(lo, hi, 0.36)),
			Vector2(r * 0.42, lerpf(lo, hi, 0.78)),
			Vector2(r * 0.8, hi)
		]
	)
	for k in bays:
		var inside := bay - 0.4
		var n := maxi(1, roundi(inside / BALUSTER_STEP))
		for i in n:
			var x := -half.x + bay * k + 0.2 + inside * (float(i) + 0.5) / n
			t.lathe(stone, profile, Vector3(x, 0, 0), 6)


## Iron posts and rails with a fine mesh of uprights, to see a train through.
static func _fence(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var iron := ToyMesh.paint(cache, "_fair_fence", FENCE, 0.55, 0.25)
	var span := half.x * 2.0
	var posts := maxi(1, roundi(span / FENCE_STEP))
	for k in posts + 1:
		var x := clampf(-half.x + span * k / posts, -half.x + 0.04, half.x - 0.04)
		t.box(iron, Vector3(0.07, half.y * 2.0, 0.07), Vector3(x, 0, 0))
	for y: float in [half.y - 0.05, 0.1, -half.y + 0.12]:
		t.box(iron, Vector3(span, 0.05, 0.04), Vector3(0, y, 0))
	var bars := maxi(1, roundi(span / 0.3))
	for k in bars:
		var x := -half.x + span * (float(k) + 0.5) / bars
		var foot := Vector3(x, -half.y + 0.12, 0)
		t.tube(iron, PackedVector3Array([foot, Vector3(x, half.y - 0.05, 0)]), 0.009, 3)


## The floor and the painted, mirrored middle; the canopy is dressing.
static func _carousel(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var y0 := -half.y
	var r := half.x
	var red := ToyMesh.paint(cache, "_fair_red", RED, 0.55)
	var cream := ToyMesh.paint(cache, "_fair_cream", CREAM, 0.6)
	var gold := ToyMesh.paint(cache, "_fair_gold", GOLD, 0.4, 0.5)
	var boards := ToyMesh.paint(cache, "_fair_wood", WOOD, 0.8)
	var mirror := ToyMesh.paint(cache, "_fair_mirror", MIRROR, 0.08, 0.7)
	var step := PackedVector2Array(
		[Vector2(r, y0), Vector2(r, y0 + 0.14), Vector2(r - 0.1, y0 + 0.16)]
	)
	t.lathe(red, step, Vector3.ZERO, 36)
	t.lathe(
		cream,
		PackedVector2Array([Vector2(r - 0.1, y0 + 0.16), Vector2(r - 0.1, y0 + DECK)]),
		Vector3.ZERO,
		36
	)
	t.lathe(
		boards,
		PackedVector2Array([Vector2(r - 0.1, y0 + DECK), Vector2(DRUM, y0 + DECK)]),
		Vector3.ZERO,
		36
	)
	var foot := y0 + DECK
	var head := y0 + EAVE + 0.1
	t.lathe(
		red,
		PackedVector2Array(
			[
				Vector2(DRUM + 0.12, foot),
				Vector2(DRUM + 0.12, foot + 0.3),
				Vector2(DRUM, foot + 0.36),
				Vector2(DRUM, head - 0.36),
				Vector2(DRUM + 0.14, head - 0.2),
				Vector2(DRUM + 0.14, head)
			]
		),
		Vector3.ZERO,
		12
	)
	for k in 12:  # panels: a mirror, a painted one, a mirror
		var rot := Basis(Vector3.UP, TAU * (k + 0.5) / 12.0)
		var face := mirror if k % 2 == 0 else cream
		var high := head - foot - 1.0
		var at := rot * Vector3(0, (foot + head) * 0.5, DRUM * cos(PI / 12.0) + 0.01)
		t.box(gold, Vector3(0.4, high + 0.1, 0.03), at, rot)
		t.box(face, Vector3(0.32, high, 0.05), at, rot)


## A striped tent on a scalloped rim, bulbs round it and a gold ball on top.
static func _canopy(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var y0 := -half.y
	var r := half.x + 0.12
	var red := ToyMesh.cloth(cache, "_fair_cloth_red", RED)
	var cream := ToyMesh.cloth(cache, "_fair_cloth_cream", CREAM)
	var gold := ToyMesh.paint(cache, "_fair_gold", GOLD, 0.4, 0.5)
	var bulb := bulb_material(cache)
	var rim := y0 + EAVE
	var top := Vector3(0, half.y - 0.1, 0)
	for k in GORES:
		var a0 := TAU * k / GORES
		var a1 := TAU * (k + 1) / GORES
		var p := Vector3(sin(a0) * r, rim, cos(a0) * r)
		var q := Vector3(sin(a1) * r, rim, cos(a1) * r)
		var out := Vector3(sin((a0 + a1) * 0.5), 0.0, cos((a0 + a1) * 0.5))
		# the tent sags between its rim and its top
		var pm := p.lerp(top, 0.5) + Vector3.DOWN * 0.16
		var qm := q.lerp(top, 0.5) + Vector3.DOWN * 0.16
		var cloth := red if k % 2 == 0 else cream
		var up := (out + Vector3.UP * 2.4).normalized()
		t.sheet(cloth, [p, q, qm, pm], up)
		t.sheet(cloth, [pm, qm, top, top], (out + Vector3.UP * 1.6).normalized())
		var low := (p + q) * 0.5 + Vector3.DOWN * 0.42
		var drop := Vector3.DOWN * 0.24
		t.sheet(cream if k % 2 == 0 else red, [p, q, q + drop, p + drop], out)
		t.sheet(cream if k % 2 == 0 else red, [p + drop, q + drop, low, low], out)
		t.ball(bulb, 0.05, p + out * 0.02 + Vector3.UP * 0.02, Vector3.ONE, 6)
		t.ball(bulb, 0.05, (p + q) * 0.5 + out * 0.02, Vector3.ONE, 6)
	var high := Vector3.UP
	var fly := top + Vector3.RIGHT * FLAG_LONG
	t.ball(gold, 0.16, top + Vector3.UP * 0.14, Vector3.ONE, 10)
	t.tube(gold, PackedVector3Array([top, top + Vector3.UP * 0.62]), 0.025)
	t.sheet(
		red,
		[top + high * FLAG[0], fly + high * FLAG[1], fly + high * FLAG[2], top + high * FLAG[3]],
		Vector3.BACK
	)


## The sweet cart: a striped box on two wheels, a tub on top, a rail of
## cotton candy behind it.
static func _cart(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var y0 := -half.y
	var pink := ToyMesh.paint(cache, "_fair_pink", PINK, 0.6)
	var cream := ToyMesh.paint(cache, "_fair_cream", CREAM, 0.6)
	var iron := ToyMesh.paint(cache, "_pf_iron", IRON, 0.5, 0.35)
	var brass := ToyMesh.paint(cache, "_fair_brass", BRASS, 0.35, 0.6)
	var w := half.x * 2.0
	var body := 0.62
	var n := 8
	for k in n:
		var x := -half.x + w * (float(k) + 0.5) / n
		var stripe := pink if k % 2 == 0 else cream
		t.box(stripe, Vector3(w / n, body, half.z * 1.7), Vector3(x, y0 + 0.34 + body * 0.5, 0))
	t.box(cream, Vector3(w, 0.06, half.z * 2.0), Vector3(0, y0 + 0.99, 0))
	t.lathe(  # the tub it is spun in
		brass,
		PackedVector2Array(
			[Vector2(0.24, 0.0), Vector2(0.3, 0.13), Vector2(0.26, 0.13), Vector2(0.2, 0.04)]
		),
		Vector3(-half.x * 0.45, y0 + 1.02, 0.0),
		16
	)
	for side: float in [-1.0, 1.0]:
		var hub := Vector3(-half.x * 0.35, y0 + 0.3, side * (half.z - 0.045))
		var axle := Basis(Vector3.RIGHT, PI * 0.5)
		for a in 5:
			var d := Basis(Vector3.BACK, PI * a / 5.0) * CART_SPOKE
			t.tube(iron, PackedVector3Array([hub - d, hub + d]), 0.012, 4)
		var ring := PackedVector3Array()
		for a in 17:
			ring.append(hub + Basis(Vector3.BACK, TAU * a / 16.0) * CART_TYRE)
		t.tube(iron, ring, 0.02, 5)
		t.cylinder(brass, 0.05, 0.05, 0.08, hub, 8, axle)
		var leg := Vector3(half.x - 0.1, y0 + 0.18, side * (half.z - 0.1))
		t.box(iron, CART_LEG, leg)


## Where the parasol's pole meets it.
static func _pole_top(half: Vector3) -> Vector3:
	return Vector3(half.x * 0.4, -half.y + 1.0 + PARASOL, -half.z * 0.3)


## Its parasol, over anybody's head.
static func _parasol(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var pink := ToyMesh.cloth(cache, "_fair_cloth_pink", PINK)
	var cream := ToyMesh.cloth(cache, "_fair_cloth_cream", CREAM)
	var top := _pole_top(half)
	for k in 10:
		var a0 := TAU * k / 10.0
		var a1 := TAU * (k + 1) / 10.0
		var p := top + Vector3(sin(a0) * 1.2, -0.42, cos(a0) * 1.2)
		var q := top + Vector3(sin(a1) * 1.2, -0.42, cos(a1) * 1.2)
		var out := Vector3(sin((a0 + a1) * 0.5), 2.2, cos((a0 + a1) * 0.5)).normalized()
		var cloth := pink if k % 2 == 0 else cream
		t.sheet(cloth, [p, q, top, top], out)
		var flat := Vector3(out.x, 0.0, out.z).normalized()
		t.sheet(cloth, [p, q, q + Vector3.DOWN * 0.14, p + Vector3.DOWN * 0.14], flat)


## The parasol's pole and, beside it, the clouds of cotton candy for sale.
static func _floss(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var y0 := -half.y
	var iron := ToyMesh.paint(cache, "_pf_iron", IRON, 0.5, 0.35)
	var top := _pole_top(half)
	t.tube(iron, PackedVector3Array([top + Vector3.DOWN * PARASOL, top]), 0.022)
	var stick := ToyMesh.paint(cache, "_fair_cream", CREAM, 0.6)
	var floss: Array[Material] = [
		ToyMesh.paint(cache, "_floss_pink", PINK.lightened(0.15), 1.0),
		ToyMesh.paint(cache, "_floss_sky", SKY, 1.0)
	]
	for k in 5:
		var at := Vector3(-half.x * 0.05 + 0.16 * k, y0 + 1.02, half.z * 0.45)
		t.tube(stick, PackedVector3Array([at, at + Vector3.UP * 0.2]), 0.01, 4)
		var cloud := floss[k % 2]
		var middle := at + Vector3.UP * 0.32
		t.ball(cloud, 0.1, middle, FLOSS, 9)
		t.ball(cloud, 0.07, middle + FLOSS_TOP, Vector3.ONE, 7)


## A coin viewfinder on its post, looking out to -z: two eyepieces behind, two
## lenses ahead, the box for the coins under them.
static func _viewfinder(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var y0 := -half.y
	var steel := ToyMesh.paint(cache, "_fair_steel", STEEL, 0.45, 0.3)
	var brass := ToyMesh.paint(cache, "_fair_brass", BRASS, 0.35, 0.6)
	var glass := ToyMesh.paint(cache, "_fair_glass", Color("#1d2c36"), 0.05, 0.4)
	var r := half.x
	t.lathe(
		steel,
		PackedVector2Array(
			[
				Vector2(r, y0),
				Vector2(r, y0 + 0.06),
				Vector2(r * 0.5, y0 + 0.14),
				Vector2(r * 0.42, half.y - 0.46),
				Vector2(r * 0.7, half.y - 0.42)
			]
		),
		Vector3.ZERO,
		12
	)
	t.box(brass, FINDER_BOX, Vector3(0, half.y - 0.38, 0))
	t.box(steel, FINDER_HEAD, Vector3(0, half.y - 0.2, 0))
	t.box(steel, FINDER_LID, Vector3(0, half.y - 0.08, 0))
	var ahead := Basis(Vector3.RIGHT, PI * 0.5)
	for side: float in [-1.0, 1.0]:
		var x := side * 0.085
		t.cylinder(brass, 0.066, 0.066, 0.06, Vector3(x, half.y - 0.2, 0.17), 14, ahead)
		t.cylinder(glass, 0.052, 0.052, 0.066, Vector3(x, half.y - 0.2, 0.172), 14, ahead)
		t.cylinder(brass, 0.036, 0.042, 0.06, Vector3(x, half.y - 0.19, -0.17), 10, ahead)


## The funicular's signal: an iron post, a hooded lamp, a plate. FairLife
## lights it.
static func _signal(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var y0 := -half.y
	var iron := ToyMesh.paint(cache, "_pf_iron", IRON, 0.5, 0.35)
	var cream := ToyMesh.paint(cache, "_fair_cream", CREAM, 0.6)
	var red := ToyMesh.paint(cache, "_fair_red", RED, 0.55)
	var r := half.x
	var tall := half.y * 2.0
	for k in 5:  # banded, so it is seen
		var band := cream if k % 2 == 0 else red
		var h := (tall - 0.7) / 5.0
		t.cylinder(band, r * 0.8, r * 0.8, h, Vector3(0, y0 + 0.1 + h * (k + 0.5), 0), 10)
	t.cylinder(iron, r, r, 0.1, Vector3(0, y0 + 0.05, 0), 12)
	t.box(iron, LAMP_BOX, Vector3(0, half.y - 0.27, 0))


## One of the funfair's posts: a red and cream twist and a gold knob.
static func _post(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var y0 := -half.y
	var red := ToyMesh.paint(cache, "_fair_red", RED, 0.55)
	var cream := ToyMesh.paint(cache, "_fair_cream", CREAM, 0.6)
	var gold := ToyMesh.paint(cache, "_fair_gold", GOLD, 0.4, 0.5)
	var r := half.x
	t.cylinder(red, r, r, 0.22, Vector3(0, y0 + 0.11, 0), 12)
	t.cylinder(cream, r * 0.72, r * 0.72, half.y * 2.0 - 0.4, Vector3(0, 0.0, 0), 12)
	var twist := PackedVector3Array()
	var turns := roundi(half.y * 2.0 / 0.8)
	for k in turns * 10 + 1:
		var f := float(k) / (turns * 10)
		var a := TAU * turns * f
		var y := lerpf(y0 + 0.3, half.y - 0.26, f)
		twist.append(Vector3(sin(a) * r * 0.66, y, cos(a) * r * 0.66))
	t.tube(red, twist, r * 0.3, 5)
	t.ball(gold, r * 0.98, Vector3(0, half.y - r, 0), Vector3.ONE, 10)
