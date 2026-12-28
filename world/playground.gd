class_name Playground
extends RefCounted
## The garden half of the square at Pep Ventura (docs/specs/badalona.md), after the
## portfolio walk's: a clipped hedge in a ring of stone, a climbing tower with a
## slide, and animals on springs. Everything is inside its collider.

const STONE := Color("#cfc6b4")
const HEDGE := Color("#3f6b35")
const SHRUB := Color("#6f9348")
const BLOOM := Color("#d8637c")
const BLUE := Color("#3d73c7")
const YELLOW := Color("#f0a92a")
const PINK := Color("#d9486f")
const GREEN := Color("#7fae3a")
const STEEL := Color("#8b9093")
const DECK := 1.35  # m up
const SIDES := [-1.0, 1.0]


static func build(t: ToyMesh, s: Solid, cache: Dictionary[String, Material]) -> void:
	match s.kind.id:
		"round_bed":
			_bed(t, s, cache)
		"play_tower":
			_tower(t, s.half, cache)
		"spring_rider":
			_rider(t, s.half, cache)


static func _bed(t: ToyMesh, s: Solid, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.paint(cache, "_play_stone", STONE, 0.9)
	var hedge := ToyMesh.paint(cache, "_play_hedge", HEDGE, 0.95)
	var shrub := ToyMesh.paint(cache, "_play_shrub", SHRUB, 0.95)
	var bloom := ToyMesh.paint(cache, "_play_bloom", BLOOM, 0.9)
	var r := s.radius()
	t.cylinder(stone, r, r, 0.34, Vector3.UP * 0.17, 40)
	var clipped := PackedVector2Array()
	for p: Vector2 in [Vector2(0.55, 0.3), Vector2(0.12, 0.3), Vector2(0.12, 0.86)]:
		clipped.append(Vector2(r - p.x, p.y))
	clipped.append(Vector2(r - 0.2, s.half.y * 2.0))
	clipped.append(Vector2(r - 0.62, s.half.y * 2.0))
	clipped.append(Vector2(r - 0.7, 0.3))
	t.lathe(hedge, clipped, Vector3.ZERO, 40)
	for k in 17:
		var a := k * 2.4
		var at := Vector3(cos(a), 0.0, sin(a)) * (0.32 * sqrt(float(k)))
		var big := 0.26 + 0.06 * absf(sin(k * 2.1))
		var mat := bloom if k % 5 == 2 else shrub
		t.ball(mat, big, at + Vector3.UP * 0.5, Vector3(1.0, 0.95, 1.0), 7)  # coord-ok


## Four posts, a deck and a roof, a ladder at the back and the slide in front (+z).
static func _tower(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var blue := ToyMesh.paint(cache, "_play_blue", BLUE, 0.5)
	var yellow := ToyMesh.paint(cache, "_play_yellow", YELLOW, 0.5)
	var pink := ToyMesh.paint(cache, "_play_pink", PINK, 0.5)
	var wide := half.x * 2.0
	var mid := -half.z + half.x + 0.05
	var top := half.y * 2.0
	for x: float in SIDES:
		for z: float in SIDES:
			var post := Vector3(x * (half.x - 0.06), (top - 0.5) * 0.5, mid + z * (half.x - 0.06))
			t.box(blue, Vector3(0.11, top - 0.5, 0.11), post)
	t.box(yellow, Vector3(wide - 0.1, 0.1, wide - 0.1), Vector3(0.0, DECK, mid))
	for x: float in SIDES:
		var side := Vector3(x * (half.x - 0.05), DECK + 0.4, mid)
		t.box(pink, Vector3(0.05, 0.6, wide - 0.2), side)
		var tilt := Basis(Vector3.BACK, -x * 0.62)
		var slope := Vector3(x * half.x * 0.5, top - 0.27, mid)
		t.box(pink, Vector3(half.x * 1.2, 0.06, wide), slope, tilt)
	for k in 4:
		var rung := Vector3(0.0, 0.28 + k * 0.3, -half.z + 0.05)
		t.box(yellow, Vector3(wide - 0.2, 0.06, 0.06), rung)
	# the slide: steep, then flat for the last bit
	var from := Vector3(0.0, DECK + 0.05, mid + half.x)
	var knee := Vector3(0.0, 0.32, half.z - 0.5)
	var foot := Vector3(0.0, 0.26, half.z)
	for run: Array in [[from, knee], [knee, foot]]:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		var lie := Basis(Vector3.RIGHT, atan2(a.y - b.y, b.z - a.z))
		var long := a.distance_to(b)
		t.box(yellow, Vector3(0.62, 0.05, long), (a + b) * 0.5, lie)
		for x: float in SIDES:
			var lip := (a + b) * 0.5 + Vector3(x * 0.31, 0.0, 0.0) + lie * Vector3.UP * 0.08
			t.box(yellow, Vector3(0.05, 0.2, long), lip, lie)
	t.box(blue, Vector3(0.5, 0.26, 0.08), Vector3(0.0, 0.13, half.z - 0.3))  # coord-ok


## A dog on a spring: she will have an opinion.
static func _rider(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var steel := ToyMesh.paint(cache, "_play_steel", STEEL, 0.4, 0.5)
	var green := ToyMesh.paint(cache, "_play_green", GREEN, 0.5)
	var yellow := ToyMesh.paint(cache, "_play_yellow", YELLOW, 0.5)
	var coil := PackedVector3Array()
	for k in 33:
		var a := TAU * k / 8.0
		coil.append(Vector3(cos(a) * 0.11, 0.04 + k * 0.0105, sin(a) * 0.11))
	t.tube(steel, coil, 0.018, 5)
	t.cylinder(steel, 0.17, 0.17, 0.04, Vector3.UP * 0.02, 14)
	var body := Vector3(0.0, 0.52, -0.04)  # coord-ok
	t.box(green, Vector3(0.1, 0.24, 0.7), body)  # coord-ok
	t.box(green, Vector3(0.1, 0.34, 0.24), Vector3(0.0, 0.76, half.z - 0.2))  # coord-ok
	t.box(green, Vector3(0.1, 0.12, 0.14), Vector3(0.0, 0.72, half.z - 0.07))  # coord-ok
	t.box(green, Vector3(0.1, 0.24, 0.07), Vector3(0.0, 0.7, -half.z + 0.08))  # coord-ok
	t.box(yellow, Vector3(0.3, 0.06, 0.3), Vector3(0.0, 0.66, -0.1))  # coord-ok
	t.box(yellow, Vector3(half.x * 2.0, 0.045, 0.045), Vector3(0.0, 0.84, 0.18))  # coord-ok
	t.box(yellow, Vector3(half.x * 2.0, 0.045, 0.1), Vector3(0.0, 0.34, 0.08))  # coord-ok
