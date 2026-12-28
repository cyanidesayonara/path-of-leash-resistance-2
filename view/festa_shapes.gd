class_name FestaShapes
extends RefCounted
## What the neighbors hang over a street for the Festa Major
## (docs/specs/festa-de-gracia.md, The streets), made of paper, bottles and
## string. Each hangs from the origin down, about a meter across.

enum Motif { SEA, GARDEN, SKY, KITCHEN, UMBRELLAS, LANTERNS }

const RED := Color("#e5484d")
const ORANGE := Color("#f58a2e")
const YELLOW := Color("#ffc93c")
const GREEN := Color("#58b368")
const TEAL := Color("#1fc9b7")
const BLUE := Color("#3f8efc")
const NIGHT := Color("#3b3f9e")
const VIOLET := Color("#a463d8")
const PINK := Color("#ff86b0")
const WHITE := Color("#fbf3e4")
const DARK := Color("#2c2a33")


## A theme's things, each one mesh in one surface, its colors in the vertices.
static func of(theme: Motif) -> Array[Mesh]:
	var out: Array[Mesh] = []
	match theme:
		Motif.SEA:
			out = [_fish(ORANGE, WHITE), _jellyfish(PINK, VIOLET), _fish(TEAL, YELLOW), _star(RED)]
		Motif.GARDEN:
			out = [
				_flower(PINK, YELLOW), _butterfly(BLUE), _flower(WHITE, ORANGE), _butterfly(ORANGE)
			]
		Motif.SKY:
			out = [_planet(ORANGE, YELLOW), _star(YELLOW), _planet(TEAL, PINK), _rocket()]
		Motif.KITCHEN:
			out = [_prawn(), _egg(), _pan(), _lemon()]
		Motif.UMBRELLAS:
			out = [_umbrella(RED), _umbrella(YELLOW), _umbrella(TEAL), _umbrella(VIOLET)]
		Motif.LANTERNS:
			out = [_lantern(RED), _lantern(YELLOW), _lantern(PINK), _lantern(BLUE)]
	return out


## `t`'s mesh as one surface with its materials' colors in its vertices.
## What does not `hang` free, a cord, does not sway (hung.gdshader).
static func baked(t: ToyMesh, hangs := true) -> ArrayMesh:
	var src := t.mesh()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in src.get_surface_count():
		var mat: StandardMaterial3D = src.surface_get_material(s)
		var col := mat.albedo_color.srgb_to_linear()
		col.a = 1.0 if hangs else 0.0
		var parts := src.surface_get_arrays(s)
		var verts: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = parts[Mesh.ARRAY_NORMAL]
		var order: PackedInt32Array = parts[Mesh.ARRAY_INDEX]
		for i in order:
			st.set_color(col)
			st.set_normal(norms[i])
			st.add_vertex(verts[i])
	st.index()
	return st.commit()


static func ink(col: Color) -> Material:
	return ToyMesh.paint({}, "", col)


static func _fish(body: Color, stripe: Color) -> Mesh:
	var t := ToyMesh.new()
	var skin := ink(body)
	var band := ink(stripe)
	t.ball(skin, 0.26, Vector3(0, -0.3, 0), Vector3(1.5, 0.95, 0.5), 9)
	for x: float in [-0.12, 0.1]:
		t.cylinder(band, 0.225, 0.225, 0.06, Vector3(x, -0.3, 0), 10, _across(0.56))
	t.cylinder(skin, 0.02, 0.24, 0.26, Vector3(-0.48, -0.3, 0), 4, _across(0.2))
	t.cylinder(
		band, 0.02, 0.15, 0.2, Vector3(0, -0.06, 0), 4, Basis.from_scale(Vector3(1.4, 1, 0.2))
	)
	for z: float in [-0.1, 0.1]:
		t.ball(ink(DARK), 0.035, Vector3(0.27, -0.26, z), Vector3.ONE, 6)
	return baked(t)


## A cylinder's axis along x, flattened to `flat` across the fish.
static func _across(flat: float) -> Basis:
	return Basis.from_scale(Vector3(1, 1, flat)) * Basis(Vector3.BACK, PI * 0.5)


static func _jellyfish(cap: Color, arms: Color) -> Mesh:
	var t := ToyMesh.new()
	var dome := PackedVector2Array()
	for k in 6:
		var a := PI * 0.5 * k / 5.0
		dome.append(Vector2(0.34 * cos(a), -0.34 + 0.34 * sin(a)))
	t.lathe(ink(cap), dome, Vector3.ZERO, 11)
	t.cylinder(ink(WHITE), 0.35, 0.33, 0.05, Vector3(0, -0.35, 0), 11)
	for k in 6:
		var a := TAU * k / 6.0
		var out := Vector3(cos(a), 0, sin(a))
		var line := PackedVector3Array()
		for j in 4:
			line.append(out * (0.24 + 0.05 * (j % 2)) + Vector3.DOWN * (0.36 + 0.22 * j))
		t.tube(ink(arms if k % 2 == 0 else cap), line, 0.022, 4)
	return baked(t)


static func _star(col: Color) -> Mesh:
	var t := ToyMesh.new()
	var mat := ink(col)
	var mid := Vector3(0, -0.4, 0)
	for side: float in [-1.0, 1.0]:
		var tip := mid + Vector3(0, 0, 0.11 * side)
		for k in 10:
			var a := _point(k) + mid
			var b := _point(k + 1) + mid
			var n := (a - tip).cross(b - tip).normalized()
			n = n if n.z * side > 0.0 else -n
			t.leaf(mat, [tip, a, b], n, [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN])
	return baked(t)


static func _point(k: int) -> Vector3:
	var a := PI * 0.5 + TAU * k / 10.0
	return Vector3(cos(a), sin(a), 0.0) * (0.4 if k % 2 == 0 else 0.18)


## Head down, as they hang them.
static func _flower(petals: Color, heart: Color) -> Mesh:
	var t := ToyMesh.new()
	t.tube(ink(GREEN), PackedVector3Array([Vector3.ZERO, Vector3(0, -0.34, 0)]), 0.03, 5)
	for k in 7:
		var a := TAU * k / 7.0
		var at := Vector3(cos(a) * 0.25, -0.4, sin(a) * 0.25)
		t.ball(ink(petals), 0.15, at, Vector3(1.0, 0.45, 1.0), 7)
	t.ball(ink(heart), 0.15, Vector3(0, -0.44, 0), Vector3(1.0, 0.7, 1.0), 9)
	return baked(t)


static func _butterfly(col: Color) -> Mesh:
	var t := ToyMesh.new()
	t.ball(ink(DARK), 0.05, Vector3(0, -0.3, 0), Vector3(1.0, 1.0, 5.0), 6)
	for side: float in [-1.0, 1.0]:
		var up := Basis(Vector3.BACK, 0.45 * side)
		for w: Array in [[col, 0.23, 0.14], [col.lightened(0.35), 0.16, -0.17]]:
			var shade: Color = w[0]
			var r: float = w[1]
			var z: float = w[2]
			var at := Vector3(0, -0.3, z) + up * Vector3(r * side, 0, 0)
			t.cylinder(ink(shade), r, r, 0.025, at, 9, up)
			t.cylinder(ink(WHITE), r * 0.4, r * 0.4, 0.034, at, 7, up)
	return baked(t)


static func _planet(ball: Color, ring: Color) -> Mesh:
	var t := ToyMesh.new()
	var mid := Vector3(0, -0.4, 0)
	t.ball(ink(ball), 0.27, mid, Vector3.ONE, 11)
	var tilt := Basis(Vector3.BACK, 0.4)
	var profile := PackedVector2Array(
		[Vector2(0.34, -0.012), Vector2(0.48, -0.012), Vector2(0.48, 0.012), Vector2(0.34, 0.012)]
	)
	t.lathe(ink(ring), profile, mid, 16, tilt)
	return baked(t)


static func _rocket() -> Mesh:
	var t := ToyMesh.new()
	var lean := Basis(Vector3.BACK, 0.5)
	var mid := Vector3(0, -0.45, 0)
	var hull := PackedVector2Array(
		[Vector2(0.09, -0.3), Vector2(0.15, -0.1), Vector2(0.14, 0.1), Vector2(0.09, 0.22)]
	)
	t.lathe(ink(WHITE), hull, mid, 10, lean)
	t.cylinder(ink(RED), 0.092, 0.0, 0.18, mid + lean * Vector3(0, 0.31, 0), 10, lean)
	t.cylinder(ink(ORANGE), 0.0, 0.08, 0.18, mid + lean * Vector3(0, -0.39, 0), 7, lean)
	for k in 3:
		var turn := lean * Basis(Vector3.UP, TAU * k / 3.0)
		t.box(ink(RED), Vector3(0.18, 0.2, 0.025), mid + turn * Vector3(0.17, -0.22, 0), turn)
	t.ball(ink(BLUE), 0.06, mid + lean * Vector3(0, 0.02, 0.12), Vector3.ONE, 7)
	return baked(t)


static func _prawn() -> Mesh:
	var t := ToyMesh.new()
	for k in 7:
		var a := lerpf(-0.6, 3.5, k / 6.0)
		var at := Vector3(cos(a) * 0.27, -0.38 + sin(a) * 0.27, 0)
		var mat := ink(ORANGE if k % 2 == 0 else ORANGE.lightened(0.35))
		t.ball(mat, 0.15 - 0.014 * k, at, Vector3.ONE, 8)
		if k > 0 and k < 6:
			var foot := at * Vector3(0.62, 1, 1) + Vector3(0, -0.02, 0)
			t.tube(ink(RED), PackedVector3Array([at, foot]), 0.016, 4)
	t.ball(ink(DARK), 0.03, Vector3(0.28, -0.5, 0.11), Vector3.ONE, 6)
	t.cylinder(ink(RED), 0.14, 0.03, 0.14, Vector3(-0.29, -0.52, 0), 5)
	return baked(t)


## Fried, seen from below.
static func _egg() -> Mesh:
	var t := ToyMesh.new()
	var tilt := Basis(Vector3.RIGHT, 0.9)
	for k in 6:
		var a := TAU * k / 6.0
		var r := 0.2 + 0.03 * (k % 3)
		t.cylinder(
			ink(WHITE),
			r,
			r,
			0.05,
			Vector3(0, -0.4, 0) + tilt * Vector3(cos(a), 0, sin(a)) * 0.17,
			9,
			tilt
		)
	t.ball(ink(YELLOW), 0.17, Vector3(0, -0.4, 0), Vector3(1.0, 0.8, 1.0), 9)
	return baked(t)


## A paella, tipped to be admired.
static func _pan() -> Mesh:
	var t := ToyMesh.new()
	var tilt := Basis(Vector3.RIGHT, 1.0)
	var mid := Vector3(0, -0.45, 0)
	t.cylinder(ink(DARK), 0.4, 0.43, 0.09, mid, 14, tilt)
	t.cylinder(ink(YELLOW), 0.37, 0.37, 0.03, mid + tilt * Vector3(0, 0.05, 0), 14, tilt)
	var bits: Array[Color] = [RED, GREEN, ORANGE]
	for k in 6:
		var a := TAU * k / 6.0
		var at := mid + tilt * Vector3(cos(a) * 0.22, 0.08, sin(a) * 0.22)
		t.ball(ink(bits[k % 3]), 0.06, at, Vector3.ONE, 6)
	for side: float in [-1.0, 1.0]:
		t.ball(ink(RED), 0.06, mid + Vector3(0.45 * side, 0, 0), Vector3(1, 0.6, 1.4), 6)
	return baked(t)


static func _lemon() -> Mesh:
	var t := ToyMesh.new()
	var mid := Vector3(0, -0.34, 0)
	t.ball(ink(YELLOW), 0.22, mid, Vector3(1.0, 1.25, 1.0), 9)
	t.ball(ink(YELLOW), 0.07, mid + Vector3(0, -0.28, 0), Vector3.ONE, 6)
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.BACK, 0.5 * side)
		t.box(ink(GREEN), Vector3(0.3, 0.02, 0.13), Vector3(0.16 * side, -0.05, 0), turn)
	return baked(t)


static func _umbrella(col: Color) -> Mesh:
	var t := ToyMesh.new()
	var cloth := PackedVector2Array(
		[Vector2(0.62, -0.34), Vector2(0.56, -0.2), Vector2(0.36, -0.07), Vector2(0.0, 0.0)]
	)
	t.lathe(ink(col), cloth, Vector3.ZERO, 8)
	t.cylinder(ink(col.lightened(0.45)), 0.63, 0.62, 0.05, Vector3(0, -0.35, 0), 8)
	t.tube(ink(WHITE), PackedVector3Array([Vector3.ZERO, Vector3(0, -0.8, 0)]), 0.018, 5)
	t.tube(
		ink(DARK),
		PackedVector3Array([Vector3(0, -0.8, 0), Vector3(0.05, -0.87, 0), Vector3(0.11, -0.8, 0)]),
		0.025,
		5
	)
	return baked(t)


static func _lantern(col: Color) -> Mesh:
	var t := ToyMesh.new()
	var ribs := PackedVector2Array()
	for k in 9:
		var a := lerpf(-1.25, 1.25, k / 8.0)
		ribs.append(Vector2(cos(a) * (0.33 if k % 2 == 0 else 0.29), -0.42 + sin(a) * 0.33))
	t.lathe(ink(col), ribs, Vector3.ZERO, 11)
	for y: float in [-0.09, -0.75]:
		t.cylinder(ink(DARK), 0.12, 0.12, 0.05, Vector3(0, y, 0), 9)
	for k in 5:
		var a := TAU * k / 5.0
		var at := Vector3(cos(a), 0, sin(a)) * 0.06
		var tail := PackedVector3Array([at + Vector3(0, -0.76, 0), at + Vector3(0, -1.05, 0)])
		t.tube(ink(YELLOW), tail, 0.014, 4)
	return baked(t)
