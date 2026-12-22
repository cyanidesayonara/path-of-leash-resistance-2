class_name DogShapes
extends RefCounted
## The dog's meshes (docs/specs/dog-body.md): smooth skins lofted through
## oval rings (SkinMesh), their markings painted per vertex. Metres; every part in the
## frame of its own joint (DogBody), nose toward -z.

const INK := Color("#17141a")
const EYE := Color("#faf5e8")
const IRIS := Color("#a5622a")
const TONGUE := Color("#ef7f90")

## A breed: its proportions (1 is Millie's) and its coat. `ear` is fold, up
## or drop; `tail` is long, stub or plume.
const MASK_EYE := Vector3(0.056, 0.082, -0.085)  # the middle of an eye's black patch
const BREEDS: Dictionary[String, Dictionary] = {
	"mutt":
	{
		"leg": 1.0,
		"girth": Vector2(1.0, 1.0),
		"length": 1.0,
		"head": 1.12,
		"muzzle": 0.84,
		"ear": "fold",
		"tail": "long",
		"coat": Color("#38332f"),
		"shade": Color("#252120"),
		"mark": Color("#efe8dc"),
		"muzzle_color": Color("#7f756d"),
		"grizzle": 0.8,
		"silver": Color("#b3a595"),
		"beard": Color("#bd9470"),
		"ear_color": Color("#1f1b20"),
		"brindle": 0.75,
		"mask": Color("#1b181a"),
		"shaggy": 1.0,
		"collar": Color("#d92630"),
	},
	"corgi":
	{
		"leg": 0.58,
		"girth": Vector2(1.14, 1.05),
		"length": 1.12,
		"head": 1.04,
		"muzzle": 0.86,
		"ear": "up",
		"tail": "stub",
		"coat": Color("#d98538"),
		"shade": Color("#c06d28"),
		"mark": Color("#f7eedd"),
		"muzzle_color": Color("#f7eedd"),
		"grizzle": 0.0,
		"collar": Color("#ffb020"),
		"shaggy": 0.6,
		"skull": 1.12,
		"pattern": "sable",
		"silver": Color("#8a4a1f"),
		"socks": 0.55,
		"ear_in": Color("#eebfa8"),
	},
	"galgo":
	{
		"leg": 1.26,
		"girth": Vector2(0.76, 0.92),
		"length": 1.08,
		"head": 0.86,
		"muzzle": 1.3,
		"ear": "drop",
		"tail": "long",
		"coat": Color("#b8956a"),
		"shade": Color("#947350"),
		"mark": Color("#e6d5b5"),
		"muzzle_color": Color("#d9c29b"),
		"grizzle": 0.0,
		"collar": Color("#ffb020"),
		"shaggy": 0.24,
		"skull": 0.9,
		"tuck": 1.0,
		"pattern": "tiger",
		"silver": Color("#5b4733"),
		"socks": 0.12,
	},
	"bichon":
	{
		"leg": 0.8,
		"girth": Vector2(1.3, 1.2),
		"length": 0.88,
		"head": 1.22,
		"muzzle": 0.62,
		"ear": "drop",
		"tail": "plume",
		"coat": Color("#f4f1ea"),
		"shade": Color("#dcd5c8"),
		"mark": Color("#fbf9f4"),
		"muzzle_color": Color("#fbf9f4"),
		"grizzle": 0.0,
		"collar": Color("#ffb020"),
		"curls": 0.007,
		"shaggy": 1.25,
		"skull": 1.16,
		"pattern": "plain",
		"silver": Color("#fffdf8"),
		"socks": 0.0,
	},
	"podenco":
	{
		"leg": 1.14,
		"girth": Vector2(0.84, 0.94),
		"length": 1.02,
		"head": 0.92,
		"muzzle": 1.16,
		"ear": "up",
		"tail": "long",
		"coat": Color("#bd5c32"),
		"shade": Color("#994423"),
		"mark": Color("#f3e9da"),
		"muzzle_color": Color("#f3e9da"),
		"grizzle": 0.0,
		"collar": Color("#ffb020"),
		"shaggy": 0.24,
		"skull": 0.94,
		"tuck": 0.6,
		"pattern": "pied",
		"silver": Color("#f6eee1"),
		"socks": 0.5,
		"ear_in": Color("#eab39a"),
	},
}

## Rings: [z, y, half width, half height], rump to chest.
const TORSO: Array[Vector4] = [
	Vector4(0.318, 0.045, 0.004, 0.004),
	Vector4(0.295, 0.04, 0.07, 0.075),
	Vector4(0.22, 0.03, 0.112, 0.115),
	Vector4(0.1, 0.03, 0.098, 0.095),
	Vector4(-0.02, 0.022, 0.108, 0.108),
	Vector4(-0.15, 0.008, 0.125, 0.14),
	Vector4(-0.25, 0.012, 0.11, 0.135),
	Vector4(-0.318, 0.03, 0.062, 0.08),
	Vector4(-0.338, 0.035, 0.004, 0.004),
]
const NECK: Array[Vector4] = [
	Vector4(0.06, -0.06, 0.07, 0.07),
	Vector4(0.0, 0.0, 0.096, 0.098),
	Vector4(-0.055, 0.075, 0.083, 0.086),
	Vector4(-0.1, 0.15, 0.078, 0.08),
	Vector4(-0.12, 0.2, 0.05, 0.05),
]
## Skull to muzzle tip.
const HEAD: Array[Vector4] = [
	Vector4(0.1, 0.045, 0.004, 0.004),
	Vector4(0.082, 0.045, 0.058, 0.058),
	Vector4(0.02, 0.05, 0.1, 0.096),
	Vector4(-0.05, 0.044, 0.093, 0.086),
	Vector4(-0.1, 0.012, 0.069, 0.061),
	Vector4(-0.165, -0.004, 0.06, 0.053),
	Vector4(-0.215, -0.008, 0.056, 0.046),
	Vector4(-0.242, -0.006, 0.038, 0.031),
	Vector4(-0.25, -0.004, 0.004, 0.004),
]
const SKULL_END := -0.1  # z where the muzzle starts


static func breed(id: String) -> Dictionary:
	return BREEDS[id if BREEDS.has(id) else "mutt"]


static func torso(b: Dictionary) -> ArrayMesh:
	var g: Vector2 = b["girth"]
	var stretch: float = b["length"]
	var tuck: float = b.get("tuck", 0.0)
	var rings: Array[Vector4] = []
	for r in TORSO:
		# a sighthound's belly is drawn up behind a deep chest
		var waist := _near(r.x, 0.08, 0.16) * tuck
		var deep := _near(r.x, -0.2, 0.12) * tuck * 0.12
		var tall := r.w * g.y * (1.0 - waist * 0.3 + deep)
		rings.append(Vector4(r.x * stretch, r.y + waist * 0.028, r.z * g.x, tall))
	var coat: Color = b["coat"]
	var shade: Color = b["shade"]
	var mark: Color = b["mark"]
	var silver: Color = b.get("silver", coat)
	var brindle: float = b.get("brindle", 0.0)
	var paint := func(p: Vector3, n: Vector3) -> Color:
		var col := coat.lerp(shade, smoothstep(0.1, -0.8, n.y))
		# silver hairs behind the shoulders and on the haunches, not the back
		var side := smoothstep(0.75, 0.2, n.y) * smoothstep(-0.9, -0.3, n.y)
		var where := maxf(_near(p.z, -0.16, 0.1), _near(p.z, 0.22, 0.08) * 0.8)
		var streak := 0.55 + 0.45 * sin(p.z * 130.0 + p.y * 60.0)
		col = col.lerp(silver, side * where * streak * brindle)
		col = _pattern(b, col, p, n)
		# the white flash on her chest
		var flash := absf(p.x) / 0.055 + absf(p.y + 0.02) / 0.13
		if p.z < -0.2 * stretch and n.z < -0.25:
			col = col.lerp(mark, smoothstep(1.15, 0.85, flash))
		return col
	var shaggy: float = b.get("shaggy", 0.0)
	var hair := func(p: Vector3, n: Vector3) -> float:
		# longest on the chest and belly, close-cropped on the back
		var front := smoothstep(-0.05, -0.28, p.z)
		return (
			shaggy
			* lerpf(0.013, 0.034, maxf(front, smoothstep(0.0, -0.8, n.y)))
			* smoothstep(
				-0.29 * stretch, -0.19 * stretch, p.z + 0.12 * smoothstep(0.02, -0.06, p.y)
			)
		)
	return SkinMesh.loft(rings, paint, _curls(b), hair)


static func neck(b: Dictionary) -> ArrayMesh:
	var g: Vector2 = b["girth"]
	var rings: Array[Vector4] = []
	for r in NECK:
		rings.append(Vector4(r.x, r.y, r.z * lerpf(1.0, g.x, 0.6), r.w * lerpf(1.0, g.y, 0.6)))
	var coat: Color = b["coat"]
	var shade: Color = b["shade"]
	var paint := func(p: Vector3, n: Vector3) -> Color:
		var col := coat.lerp(shade, smoothstep(0.1, -0.8, n.y))
		if b.get("pattern", "") == "sable":  # a white ruff, all the way round
			var ruff: Color = b["mark"]
			return col.lerp(ruff, smoothstep(0.35, 0.05, n.y))
		return _pattern(b, col, p, n)
	var shaggy: float = b.get("shaggy", 0.0)
	var hair := func(_p: Vector3, _n: Vector3) -> float: return shaggy * 0.012
	return SkinMesh.loft(rings, paint, _curls(b), hair)


static func head(b: Dictionary, eye_at: Vector3) -> ArrayMesh:
	var reach: float = b["muzzle"]
	var wide: float = b.get("skull", 1.0)
	var rings: Array[Vector4] = []
	for r in HEAD:
		var z := r.x if r.x > SKULL_END else SKULL_END + (r.x - SKULL_END) * reach
		rings.append(Vector4(z, r.y, r.z * wide, r.w))
	var coat: Color = b["coat"]
	var shade: Color = b["shade"]
	var mark: Color = b["mark"]
	var grey: Color = b["muzzle_color"]
	var old: float = b["grizzle"]
	var silver: Color = b.get("silver", grey)
	var beard: Color = b.get("beard", grey)
	var mask: Color = b.get("mask", coat)
	var paint := func(p: Vector3, n: Vector3) -> Color:
		var col := coat.lerp(shade, smoothstep(0.0, -0.8, n.y))
		# silver on the crown, in the grain of the coat
		var grain := 0.75 + 0.25 * sin(p.x * 210.0) * sin(p.z * 95.0)
		var crown := smoothstep(0.1, 0.6, n.y) * smoothstep(0.1, 0.04, p.z)
		col = col.lerp(silver, crown * old * grain)
		# the grey muzzle, reaching up round the eyes
		var face := smoothstep(-0.055, -0.105, p.z + absf(p.y - 0.03) * 0.3)
		col = col.lerp(grey, face)
		# the beard, along the jaw
		col = col.lerp(beard, face * smoothstep(0.1, -0.6, n.y))
		# the white blaze between the eyes
		var blaze := smoothstep(0.02, 0.008, absf(p.x)) * smoothstep(0.02, -0.03, p.z)
		blaze *= smoothstep(-0.21, -0.17, p.z)
		var white := mark if old == 0.0 else silver
		col = col.lerp(white, blaze * smoothstep(0.2, 0.6, n.y) * (1.0 - old * 0.35))
		return col.lerp(mask, _mask(p, n)) if b.has("mask") else col
	var shaggy: float = b.get("shaggy", 0.0)
	var hair := func(p: Vector3, n: Vector3) -> float:
		var jaw := smoothstep(-0.05, -0.12, p.z) * smoothstep(0.3, -0.5, n.y)
		var crown := smoothstep(0.4, 0.9, n.y) * smoothstep(0.08, 0.0, absf(p.z))
		var bridge := smoothstep(-0.14, -0.2, p.z) * smoothstep(0.2, 0.7, n.y)
		# none beside an eye: it would comb back into it
		var clear := smoothstep(0.04, 0.066, Vector3(absf(p.x), p.y, p.z).distance_to(eye_at))
		return shaggy * (0.013 + 0.032 * jaw + 0.012 * crown) * (1.0 - bridge * 0.6) * clear
	return SkinMesh.loft(rings, paint, _curls(b) * 0.7, hair)


## How black Millie's face is there, 0-1: round the eyes and back to the
## ears, down the sides of the muzzle, and in streaks through the silver.
static func _mask(p: Vector3, n: Vector3) -> float:
	var side := Vector3(absf(p.x), p.y, p.z)
	var streak := sin(side.x * 260.0 + side.y * 190.0 + 1.4 * sin(p.z * 74.0))
	streak = smoothstep(0.1, 0.8, streak + 0.35 * sin(p.z * 41.0 + p.x * 90.0))
	var eye := smoothstep(0.068, 0.036, side.distance_to(MASK_EYE))
	var temple := smoothstep(0.045, 0.01, absf(p.y - 0.05)) * smoothstep(0.045, 0.075, side.x)
	var cheek := smoothstep(-0.1, -0.135, p.z) * smoothstep(0.55, 0.3, absf(n.y + 0.05))
	var bridge := smoothstep(-0.12, -0.19, p.z) * smoothstep(0.4, 0.8, n.y) * 0.55
	var solid := maxf(maxf(eye, temple * 0.8), maxf(cheek * 0.85, bridge))
	var chin := smoothstep(-0.35, -0.6, n.y)
	return clampf(solid * (0.8 + 0.2 * streak) + 0.3 * streak, 0.0, 0.94) * (1.0 - chin)


## What each breed's coat does besides lie there.
static func _pattern(b: Dictionary, col: Color, p: Vector3, n: Vector3) -> Color:
	var second: Color = b.get("silver", col)
	var mark: Color = b["mark"]
	match b.get("pattern", ""):
		"sable":  # dark-tipped along the back, white underneath
			col = col.lerp(second, smoothstep(0.55, 0.95, n.y) * 0.65)
			return col.lerp(mark, smoothstep(-0.35, -0.6, n.y))
		"tiger":
			var bend := p.y * 38.0 + absf(p.x) * 24.0
			var stripe := sin(p.z * 118.0 + bend + 1.6 * sin(p.z * 23.0))
			var fade := smoothstep(-0.75, -0.3, n.y)
			return col.lerp(second, smoothstep(0.3, 0.75, stripe) * fade * 0.8)
		"pied":
			var blot := sin(p.z * 19.0 + 2.2) + sin(p.x * 21.0 + p.z * 8.0 + 0.7)
			var low := smoothstep(0.1, -0.5, n.y) * 0.9
			return col.lerp(second, maxf(smoothstep(0.75, 0.95, blot), low))
	return col


## 1 at `at`, falling to 0 `wide` away.
static func _near(x: float, at: float, wide: float) -> float:
	return smoothstep(wide, 0.0, absf(x - at))


static func _curls(b: Dictionary) -> float:
	var c: float = b.get("curls", 0.0)
	return c


## A leg bone hanging down -y, `span` long, from radius `top` to `foot`.
static func bone(b: Dictionary, span: float, top: float, foot: float, lower := false) -> ArrayMesh:
	var mark: Color = b["mark"]
	var sock: float = b.get("socks", 0.0)
	var coat: Color = b["coat"]
	var shade: Color = b["shade"]
	var rings: Array[Vector4] = [
		Vector4(0.0, top * 0.9, 0.004, 0.004),
		Vector4(0.0, top * 0.6, top * 0.75, top * 0.85),
		Vector4(0.0, 0.0, top * 0.92, top * 1.05),
		Vector4(0.0, -span * 0.5, lerpf(top, foot, 0.62), lerpf(top, foot, 0.62)),
		Vector4(0.0, -span, foot, foot),
		Vector4(0.0, -span - foot * 0.8, foot * 0.6, foot * 0.6),
		Vector4(0.0, -span - foot, 0.004, 0.004),
	]
	var paint := func(p: Vector3, _n: Vector3) -> Color:
		var col := coat.lerp(shade, clampf(-p.y / span, 0.0, 1.0) * 0.6)
		if b.get("pattern", "") == "tiger":
			var ring := sin(p.y * 105.0 + p.z * 40.0)
			var second: Color = b["silver"]
			col = col.lerp(second, smoothstep(0.35, 0.8, ring) * 0.7)
		if lower:
			var ragged := 0.04 * sin(atan2(p.x, p.z) * 3.0)
			col = col.lerp(mark, smoothstep(1.0 - sock - 0.05, 1.05 - sock, -p.y / span + ragged))
		return col
	var shaggy: float = b.get("shaggy", 0.0)
	var hair := func(_p: Vector3, _n: Vector3) -> float: return shaggy * (0.009 + top * 0.15)
	return SkinMesh.loft(rings, paint, _curls(b) * 0.6, hair)


## A brow: a soft tuft over an eye, silver with black in it.
static func brow(b: Dictionary) -> ArrayMesh:
	var silver: Color = b["silver"]
	var mask: Color = b["mask"]
	var rings: Array[Vector4] = [
		Vector4(-0.012, 0.0, 0.004, 0.002),
		Vector4(-0.006, 0.0, 0.018, 0.004),
		Vector4(0.008, 0.0, 0.023, 0.004),
		Vector4(0.022, 0.0, 0.004, 0.002),
	]
	var paint := func(p: Vector3, _n: Vector3) -> Color:
		return silver.lerp(mask, 0.15 + 0.5 * smoothstep(0.008, 0.02, absf(p.x)))
	var hair := func(_p: Vector3, n: Vector3) -> float: return 0.017 * smoothstep(-0.3, 0.3, n.y)
	return SkinMesh.loft(rings, paint, 0.0, hair, Vector3(0.0, 0.1, 1.0))


## A paw, ankle at the origin, dark with white toes.
static func paw(b: Dictionary, size: float) -> ArrayMesh:
	var shade: Color = b["shade"]
	var mark: Color = b["mark"]
	var rings: Array[Vector4] = [
		Vector4(0.034, -0.004, 0.003, 0.003),
		Vector4(0.028, -0.004, 0.028, 0.02),
		Vector4(0.0, -0.002, 0.038, 0.027),
		Vector4(-0.036, -0.007, 0.041, 0.023),
		Vector4(-0.06, -0.011, 0.028, 0.016),
		Vector4(-0.066, -0.012, 0.003, 0.003),
	]
	for i in rings.size():
		rings[i] = rings[i] * size
	var paint := func(p: Vector3, _n: Vector3) -> Color:
		if b.get("socks", 0.0) > 0.3:
			return mark
		return shade.lerp(mark, smoothstep(-0.018, -0.034, p.z / size))
	return SkinMesh.loft(rings, paint)


## One link of the tail along +y, `span` long.
static func tail(b: Dictionary, span: float, from_r: float, to_r: float, tip := false) -> ArrayMesh:
	var coat: Color = b["coat"]
	var mark: Color = b["mark"]
	var rings: Array[Vector4] = [
		Vector4(0.0, -from_r * 0.7, 0.003, 0.003),
		Vector4(0.0, -from_r * 0.4, from_r * 0.8, from_r * 0.8),
		Vector4(0.0, span * 0.35, lerpf(from_r, to_r, 0.35), lerpf(from_r, to_r, 0.35)),
		Vector4(0.0, span, to_r, to_r),
		Vector4(0.0, span + to_r * 0.9, 0.003, 0.003),
	]
	var paint := func(p: Vector3, _n: Vector3) -> Color:
		return coat.lerp(mark, smoothstep(0.7, 0.95, p.y / span) if tip else 0.0)
	var shaggy: float = b.get("shaggy", 0.0)
	var hair := func(_p: Vector3, _n: Vector3) -> float: return shaggy * 0.03
	return SkinMesh.loft(rings, paint, _curls(b), hair, Vector3(0.0, 0.8, 0.5))


## The bare inside of an upright ear.
static func ear_inside(b: Dictionary) -> ArrayMesh:
	var pink: Color = b["ear_in"]
	var rings: Array[Vector4] = [
		Vector4(-0.012, 0.0, 0.024, 0.008),
		Vector4(-0.01, 0.035, 0.037, 0.01),
		Vector4(-0.004, 0.09, 0.024, 0.009),
		Vector4(-0.004, 0.13, 0.006, 0.004),
	]
	var paint := func(_p: Vector3, _n: Vector3) -> Color: return pink
	return SkinMesh.loft(rings, paint)


## The part of an ear below its fold, or the whole of one that has none.
static func ear(b: Dictionary, shape: String) -> ArrayMesh:
	var rings: Array[Vector4] = []
	match shape:
		"flap":  # hangs forward from the fold
			rings = [
				Vector4(0.012, 0.0, 0.036, 0.01),
				Vector4(0.0, 0.004, 0.056, 0.014),
				Vector4(-0.035, -0.014, 0.052, 0.013),
				Vector4(-0.066, -0.05, 0.031, 0.01),
				Vector4(-0.088, -0.072, 0.003, 0.003),
			]
		"base":
			rings = [
				Vector4(0.0, -0.025, 0.036, 0.022),
				Vector4(0.004, 0.02, 0.057, 0.02),
				Vector4(0.01, 0.055, 0.055, 0.016),
				Vector4(0.01, 0.082, 0.034, 0.008),
				Vector4(0.01, 0.086, 0.003, 0.003),
			]
		"up":
			rings = [
				Vector4(0.0, -0.025, 0.036, 0.022),
				Vector4(0.004, 0.03, 0.052, 0.018),
				Vector4(0.006, 0.09, 0.038, 0.013),
				Vector4(0.002, 0.14, 0.016, 0.009),
				Vector4(0.0, 0.158, 0.003, 0.003),
			]
		_:
			rings = [
				Vector4(0.0, 0.012, 0.018, 0.012),
				Vector4(0.004, -0.03, 0.044, 0.015),
				Vector4(0.0, -0.085, 0.047, 0.014),
				Vector4(-0.006, -0.125, 0.025, 0.01),
				Vector4(-0.008, -0.138, 0.003, 0.003),
			]
	var coat: Color = b.get("ear_color", b["coat"])
	var shade: Color = b.get("ear_color", b["shade"])
	var paint := func(_p: Vector3, n: Vector3) -> Color:
		return shade.darkened(0.15).lerp(coat, smoothstep(-0.2, 0.7, n.y + n.z * 0.5))
	return SkinMesh.loft(rings, paint, _curls(b))
