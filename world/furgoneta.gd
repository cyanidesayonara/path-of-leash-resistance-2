class_name Furgoneta
extends RefCounted
## The Fur-goneta (docs/specs/furgoneta.md): a dog groomer's van that is a
## shaggy sheepdog, a gos d'atura, half of it washed. Modelled facing +z: a
## snout over the bumper with a nose for a badge, a fringe over the windscreen,
## ears down the front corners, a collar with its tag, then coat combed back in
## locks, silver as far as the wash has got and muddy behind. FurgonetaView has
## what moves: eyes, wipers, tongue, tail and lamps.

const KIND := "fur-goneta"
const COAT := Color("#6b645d")
const COAT_LIT := Color("#8f867b")
const COAT_DARK := Color("#443e39")
const CLEAN := Color("#dedad0")
const CLEAN_LIT := Color("#f5f2ea")
const CLEAN_DARK := Color("#b3ada1")
const COLLAR := Color("#1f9e99")
const TAG := Color("#e9b93f")
const NOSE := Color("#1f1a1d")
const GLASS := Color("#29384a")
const CHROME := Color("#b9bdc2")
const RUBBER := Color("#1c1d20")
const SUDS := Color("#f1f7fb")
const LIT := Color("#ffe39a")
const INK := Color("#3a3236")
const NAME := "FUR-GONETA"
## The body's cross-section: half its width, its middle and half its height.
const WIDE := 0.96
const MIDDLE := 1.27
const TALL := 0.93
const BACK := -1.95  # m along it, where the coat starts and ends
const FACE := 1.1
const COLLAR_AT := 0.72
const WASHED := -0.45  # clean from here on
const ROWS := 15  # locks from the tail to the face
const ROUND := 21  # locks from skirt to skirt over the roof
const LOCK := 0.42  # m, how long one is
const SNOUT := Vector3(0.0, 0.86, 1.36)
const SNOUT_SIZE := Vector3(0.86, 0.47, 0.72)
const CHEEK := Vector3(0.36, 0.72, 1.72)
const NOSE_AT := Vector3(0.0, 1.1, 2.03)
const NOSE_SIZE := Vector3(1.25, 0.85, 0.8)
const BUMPER := Vector3(1.8, 0.17, 0.24)
const BUMPER_AT := Vector3(0.0, 0.4, 1.98)
const SCREEN := Vector3(1.56, 0.78, 0.05)
const SCREEN_AT := Vector3(0.0, 1.58, 1.14)
const EAR := Vector3(0.97, 1.68, 0.98)
const EAR_SIZE := Vector3(0.11, 0.56, 0.38)
const VENT_AT := Vector3(0.0, 2.24, -1.3)
const HATCH := Vector3(0.04, 0.5, 0.8)
const HATCH_AT := Vector3(1.0, 1.42, -1.25)
const BOARD := Vector3(0.05, 0.3, 1.3)
const BOARD_AT := Vector3(1.055, 1.12, 0.02)
const PAW := Vector3(0.25, 0.85, 1.0)
const TOE := Vector3(0.4, 1.0, 1.0)
const CHEEK_SIZE := Vector3(1.0, 0.72, 0.9)
const GLINT := Vector3(-0.06, 0.08, 0.1)
const BROW := Vector3(1.62, 0.2, 0.2)
const BROW_UP := Vector3(0.0, 0.45, 0.0)
const EAR_UP := Vector3(0.0, 0.5, 0.0)
const EAR_ROOT := Vector3(1.0, 0.7, 2.0)
const HATCH_FRAME := Vector3(1.0, 1.16, 1.1)
const AXLES: Array[float] = [1.25, -1.2]
const SILL := Vector3(0.0, 0.8, -0.42)
const JAW := Vector3(1.24, 0.42, 1.0)
const JAW_AT := Vector3(0.0, 0.58, 1.5)
const WHEEL := 0.36  # m


static func mesh(half: Vector3, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * half.y)
	_chassis(t, cache)
	_coat(t, cache)
	_front(t, cache)
	_trim(t, cache)
	return t.mesh()


## The name on both sides, on the bones.
static func dress(node: Node3D, s: Solid) -> void:
	for side: float in [-1.0, 1.0]:
		var text := Label3D.new()
		text.name = "Sign%d" % int(side)
		text.text = NAME
		var face := FontVariation.new()
		face.base_font = ThemeDB.fallback_font
		face.variation_embolden = 0.9
		text.font = face
		text.font_size = 96
		text.outline_size = 0
		text.pixel_size = 0.0021
		text.modulate = INK
		text.shaded = true
		text.double_sided = false
		text.rotation.y = side * PI * 0.5
		var at := Vector3(side * (BOARD_AT.x + 0.031), BOARD_AT.y - s.half.y, BOARD_AT.z)
		text.position = at
		text.visibility_range_end = GreyboxBuilder.RANGE_LOOSE
		text.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(text)


## A point of the body's outline, `f` from one skirt (0) over the roof to the
## other (1): a box with very round shoulders.
static func outline(f: float) -> Vector2:
	var a := lerpf(-0.24, PI + 0.24, f)
	var c := cos(a)
	var s := sin(a)
	return Vector2(
		WIDE * signf(c) * pow(absf(c), 0.42), MIDDLE + TALL * signf(s) * pow(absf(s), 0.55)
	)


static func _out(f: float) -> Vector3:
	var d := outline(minf(f + 0.01, 1.0)) - outline(maxf(f - 0.01, 0.0))
	return Vector3(d.y, -d.x, 0.0).normalized()


static func _chassis(t: ToyMesh, cache: Dictionary[String, Material]) -> void:
	var dark := ToyMesh.paint(cache, "fur_dark", COAT_DARK, 0.95)
	var pale := ToyMesh.paint(cache, "fur_clean_dark", CLEAN_DARK, 0.9)
	var ends: Array[float] = [BACK + 0.1, WASHED, FACE]
	for part in 2:
		var points := PackedVector3Array()
		var pick := PackedInt32Array()
		for e in 2:
			for k in ROUND + 1:
				var p := outline(k / float(ROUND))
				points.append(Vector3(p.x * 0.97, p.y * 0.985, ends[part + e]))
				if e > 0 and k > 0:
					pick.append(0)
		t.skin(points, ROUND + 1, [dark if part == 0 else pale], pick)
	ends.remove_at(1)
	# under the coat, down to the sills
	t.box(dark, Vector3(WIDE * 1.8, 0.9, FACE - BACK - 0.12), SILL)
	t.box(ToyMesh.paint(cache, "fur_clean", CLEAN, 0.9), JAW, JAW_AT)
	for z in ends:
		for k in ROUND:
			var a := outline(k / float(ROUND))
			var b := outline((k + 1) / float(ROUND))
			var hub := Vector3(0.0, MIDDLE, z)
			var rim: Array[Vector3] = [hub, Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), hub]
			t.sheet(dark, rim, Vector3.BACK * signf(z))
	var rubber := ToyMesh.paint(cache, "fur_tire", RUBBER, 0.9)
	var pad := ToyMesh.paint(cache, "fur_clean", CLEAN, 0.9)
	var turn := Basis(Vector3.BACK, PI * 0.5)
	for z in AXLES:
		for side: float in [-1.0, 1.0]:
			var hub := Vector3(side * 0.84, WHEEL, z)
			t.cylinder(rubber, WHEEL, WHEEL, 0.24, hub, 16, turn)
			# a paw for a hubcap
			var face := hub + Vector3(side * 0.12, -0.03, 0.0)
			t.ball(pad, 0.12, face, PAW, 9)
			for k in 4:
				var a := deg_to_rad(35.0 + 36.6 * k)
				var toe := face + Vector3(0.0, 0.17 * sin(a) + 0.02, 0.17 * cos(a))
				t.ball(pad, 0.045, toe, TOE, 7)


## Rows of locks laid like tiles, the tail's first, each row half a lock off
## the last, all combed back from the face.
static func _coat(t: ToyMesh, cache: Dictionary[String, Material]) -> void:
	var worn: Array[Material] = [
		ToyMesh.paint(cache, "fur_coat", COAT, 0.95),
		ToyMesh.paint(cache, "fur_lit", COAT_LIT, 0.95),
		ToyMesh.paint(cache, "fur_dark", COAT_DARK, 0.95),
	]
	var clean: Array[Material] = [
		ToyMesh.paint(cache, "fur_clean", CLEAN, 0.9),
		ToyMesh.paint(cache, "fur_clean_lit", CLEAN_LIT, 0.9),
		ToyMesh.paint(cache, "fur_clean_dark", CLEAN_DARK, 0.9),
	]
	for r in ROWS + 1:
		var z := lerpf(BACK + LOCK * 0.6, FACE, r / float(ROWS))
		for k in ROUND + 1:
			var f := clampf((k + 0.5 * (r % 2)) / ROUND, 0.0, 1.0)
			var n := absi(hash(Vector2i(r, k)))
			var three := clean if z + (n % 5) * 0.03 > WASHED else worn
			var p := outline(f)
			var out := _out(f)
			var down := Vector3.DOWN * absf(out.x)
			var comb := (Vector3.FORWARD + down * 0.75).normalized()
			_lock(t, Vector3(p.x, p.y, z), comb, out, three, n)
	# the back doors' hair, hanging in tiers
	for tier in 5:
		for k in 10:
			var x := lerpf(-0.82, 0.82, (k + 0.5 * (tier % 2)) / 9.5)
			var n := absi(hash(Vector2i(tier, 200 + k)))
			var top := minf(0.75 + 0.36 * tier, outline(0.5).y - 0.06 - absf(x) * 0.12)
			_lock(t, Vector3(x, top, BACK + 0.1), Vector3.DOWN, Vector3.FORWARD, worn, n)
	# the skirt, hanging past the sills
	for r in ROWS * 2:
		var z := lerpf(BACK + 0.1, FACE - 0.1, r / float(ROWS * 2 - 1))
		if minf(absf(z - AXLES[0]), absf(z - AXLES[1])) < WHEEL:
			continue
		for side: float in [0.0, 1.0]:
			var n := absi(hash(Vector2i(r, 90 + int(side))))
			var p := outline(side)
			var three := clean if z > WASHED else worn
			var comb := (Vector3.DOWN + Vector3.FORWARD * 0.35).normalized()
			_lock(t, Vector3(p.x, p.y + 0.1, z), comb, _out(side), three, n)


## One lock of hair: a leaf with a ridge down it, lit on one side.
static func _lock(
	t: ToyMesh, root: Vector3, comb: Vector3, out: Vector3, three: Array[Material], n: int
) -> void:
	var span := LOCK * (0.85 + 0.06 * (n % 6))
	var wide := 0.12 + 0.012 * ((n >> 3) % 4)
	var over := comb.cross(out).normalized()
	comb = (comb + over * (((n >> 5) % 7) - 3) * 0.06).normalized()
	var ridge := root + comb * span * 0.4 + out * 0.075
	var tip := root + comb * span + out * 0.03
	var mats: Array[Material] = [three[0], three[1 if n % 3 > 0 else 2]]
	for k in 2:
		var side := over * wide * (1.0 if k == 0 else -1.0)
		var edge := root + comb * span * 0.45 + side + out * 0.012
		var corners: Array[Vector3] = [root + out * 0.02, edge, tip, ridge]
		t.sheet(mats[k], corners, (out + side.normalized() * 0.45).normalized())


static func _front(t: ToyMesh, cache: Dictionary[String, Material]) -> void:
	var clean := ToyMesh.paint(cache, "fur_clean", CLEAN, 0.9)
	var pale := ToyMesh.paint(cache, "fur_clean_lit", CLEAN_LIT, 0.9)
	var nose := ToyMesh.paint(cache, "fur_nose", NOSE, 0.25)
	var glass := ToyMesh.paint(cache, "fur_glass", GLASS, 0.15, 0.2)
	var chrome := ToyMesh.paint(cache, "fur_chrome", CHROME, 0.25, 0.7)
	t.ball(clean, 1.0, SNOUT, SNOUT_SIZE, 20)
	for side: float in [-1.0, 1.0]:
		var cheek := CHEEK * Vector3(side, 1.0, 1.0)
		t.ball(pale, 0.36, cheek, CHEEK_SIZE, 14)
		for k in 3:
			var dot := cheek + Vector3(side * (0.06 + 0.1 * (k % 2)), 0.02 - 0.07 * k, 0.32)
			t.ball(nose, 0.018, dot, Vector3.ONE, 6)
	t.ball(nose, 0.17, NOSE_AT, NOSE_SIZE, 14)
	var pale_glint := ToyMesh.paint(cache, "fur_suds", SUDS, 0.4)
	t.ball(pale_glint, 0.035, NOSE_AT + GLINT, Vector3.ONE, 7)
	t.box(chrome, BUMPER, BUMPER_AT)
	t.box(glass, SCREEN, SCREEN_AT)
	# the fringe over the windscreen, and the brow it hangs from
	t.box(clean, BROW, SCREEN_AT + BROW_UP)
	var three: Array[Material] = [
		clean, pale, ToyMesh.paint(cache, "fur_clean_dark", CLEAN_DARK, 0.9)
	]
	for k in 15:
		var x := lerpf(-0.78, 0.78, k / 14.0)
		var root := SCREEN_AT + Vector3(x, 0.56, 0.09)
		_lock(t, root, Vector3(x * 0.35, -1.0, 0.12).normalized(), Vector3.BACK, three, 40 + k * 7)
	# the ears, and the mirrors past them
	var ear := ToyMesh.paint(cache, "fur_coat", COAT, 0.95)
	var inside := ToyMesh.paint(cache, "fur_dark", COAT_DARK, 0.95)
	for side: float in [-1.0, 1.0]:
		var at := EAR * Vector3(side, 1.0, 1.0)
		var lean := Basis(Vector3.BACK, side * 0.05)
		t.lathe(ear, _drop(), at, 12, lean * Basis.from_scale(EAR_SIZE))
		t.ball(inside, 0.1, at + EAR_UP, EAR_ROOT, 9)


## A drop's outline, for an ear: narrow where it hangs, full at the end.
static func _drop() -> PackedVector2Array:
	return PackedVector2Array(
		[
			Vector2(0.0, -1.0),
			Vector2(0.55, -0.9),
			Vector2(0.92, -0.62),
			Vector2(1.0, -0.3),
			Vector2(0.86, 0.2),
			Vector2(0.62, 0.7),
			Vector2(0.4, 1.0),
			Vector2(0.0, 1.05)
		]
	)


## The collar and its tag, the bones with the name, the hatch, the vent and
## the suds along the edge of the wash.
static func _trim(t: ToyMesh, cache: Dictionary[String, Material]) -> void:
	var collar := ToyMesh.paint(cache, "fur_collar", COLLAR, 0.5)
	var gold := ToyMesh.paint(cache, "fur_tag", TAG, 0.3, 0.5)
	var bone := ToyMesh.paint(cache, "fur_bone", CLEAN_LIT, 0.7)
	var suds := ToyMesh.paint(cache, "fur_suds", SUDS, 0.4)
	var chrome := ToyMesh.paint(cache, "fur_chrome", CHROME, 0.25, 0.7)
	for k in ROUND:
		var a := outline(k / float(ROUND))
		var b := outline((k + 1) / float(ROUND))
		var d := b - a
		var out := _out((k + 0.5) / ROUND)
		var at := Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, COLLAR_AT) + out * 0.07
		var along := Vector3(d.x, d.y, 0.0).normalized()
		var lie := Basis(along, out, along.cross(out))
		t.box(collar, Vector3(d.length() + 0.05, 0.06, 0.2), at, lie)
		var n := absi(hash(k * 31))
		var bubble := Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, WASHED) + out * 0.04
		t.ball(suds, 0.07 + 0.012 * (n % 4), bubble, Vector3.ONE, 7)
		bubble += along * 0.09 + Vector3.BACK * (0.1 - 0.05 * (n % 5))
		t.ball(suds, 0.045 + 0.01 * (n % 3), bubble, Vector3.ONE, 6)
	var flat := Basis(Vector3.BACK, PI * 0.5)
	for side: float in [-1.0, 1.0]:
		var mirror := Vector3(side, 1.0, 1.0)
		t.cylinder(gold, 0.13, 0.13, 0.03, Vector3(side * 1.06, 0.82, COLLAR_AT), 14, flat)
		t.box(bone, BOARD, BOARD_AT * mirror)
		for end: float in [-1.0, 1.0]:
			for up: float in [-1.0, 1.0]:
				var knob := Vector3(0.0, up * 0.13, end * BOARD.z * 0.5)
				t.cylinder(bone, 0.15, 0.15, 0.05, BOARD_AT * mirror + knob, 14, flat)
		var frame := HATCH_AT * mirror
		t.box(chrome, HATCH * HATCH_FRAME, frame)
		t.box(
			ToyMesh.paint(cache, "fur_lit_hatch", LIT, 0.6),
			HATCH,
			frame + Vector3(side * 0.03, 0, 0)
		)
	t.cylinder(chrome, 0.2, 0.2, 0.1, VENT_AT, 14)
	t.cylinder(chrome, 0.26, 0.1, 0.07, VENT_AT + Vector3.UP * 0.08, 14)
