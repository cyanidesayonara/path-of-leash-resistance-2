class_name PasseigFurniture
extends RefCounted
## The Passeig de Gràcia's own street furniture (docs/specs/eixample.md): the
## benches of broken white tiles, and out of them the iron lampposts that
## curl up and over the street. A bench or a lamppost whose variant is
## "passeig".

const WAY := "passeig"
const RUST := Color("#4a332b")
const REACH := 2.5  # m, how far the arm leans over the street


static func iron(cache: Dictionary[String, Material]) -> StandardMaterial3D:
	return ToyMesh.paint(cache, "_passeig_iron", RUST, 0.55, 0.35)


## A round-cornered seat of white broken tiles with a low swollen back.
static func bench(half: Vector3, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	var white := BrokenTiles.paint(cache, "white")
	var foot := -half.y
	var seat := foot + 0.44
	var size := Vector3(half.x * 2.0 - 0.1, 0.34, half.z * 2.0 - 0.14)
	t.box(white, size, Vector3(0.0, foot + 0.19, 0.0))
	t.box(white, size + Vector3(0.1, -0.22, 0.14), Vector3(0.0, seat - 0.05, 0.0))  # coord-ok: a size
	var back := PackedVector3Array()
	for k in 9:
		var u := lerpf(-1.0, 1.0, k / 8.0)
		var y := half.y - 0.16 - 0.1 * u * u
		back.append(Vector3(u * (half.x - 0.14), y, -half.z + 0.13))
	t.tube(white, back, 0.12, 8)
	t.box(
		white,
		Vector3(size.x, half.y - 0.16 - seat, 0.16),
		Vector3(0.0, (seat + half.y - 0.16) * 0.5, -half.z + 0.13)
	)
	return t.mesh()


## What grows on the post: a fat tiled foot, iron scrolls either side, and
## an arm that swings out over the street with a lantern on its end.
static func lamp(s: Solid, cache: Dictionary[String, Material], glow: Material) -> Node3D:
	var t := ToyMesh.new()
	var turn := PI * 0.5 * (1.0 if s.id.ends_with("_e") else -1.0)
	t.frame = Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO)
	var metal := iron(cache)
	var foot := -s.half.y
	var top := s.half.y
	var base := PackedVector2Array(
		[Vector2(0.25, 0.0), Vector2(0.24, 0.5), Vector2(0.2, 0.8), Vector2(0.12, 1.1)]
	)
	t.lathe(BrokenTiles.paint(cache, "white"), base, Vector3.UP * foot, 10)
	# two stems that part and meet again up the post
	for side: float in [-1.0, 1.0]:
		var stem := PackedVector3Array()
		for k in 13:
			var f := k / 12.0
			var out := absf(sin(f * PI * 3.0)) * 0.14 + 0.05
			stem.append(Vector3(0.0, lerpf(foot + 1.0, top, f), out * side))
		t.tube(metal, stem, 0.035, 5)
	var post := t
	t = ToyMesh.new()  # apart, as it hangs over heads and the post does not
	t.frame = post.frame
	var arm := PackedVector3Array()
	var under := PackedVector3Array()
	for k in 13:
		var a := PI * 0.62 * k / 12.0
		var at := Vector3(0.0, top + sin(a) * 1.15, REACH * (1.0 - cos(a)) * 0.76)
		arm.append(at)
		under.append(at + Vector3(0.0, -0.28 * sin(PI * k / 12.0) - 0.02, 0.0))
	t.tube(metal, arm, 0.055, 6)
	t.tube(metal, under, 0.035, 5)
	for k in range(1, 12, 2):
		t.tube(metal, PackedVector3Array([arm[k], under[k + 1]]), 0.025, 4)
		t.tube(metal, PackedVector3Array([under[k - 1], arm[k]]), 0.025, 4)
	_scroll(t, Vector3(0.0, top + 0.1, -0.42), 0.4, metal)
	_scroll(t, Vector3(0.0, top - 0.9, 0.42), 0.34, metal)
	var tip := arm[-1]
	t.cylinder(metal, 0.03, 0.2, 0.2, tip + Vector3.DOWN * 0.2, 8, Basis(Vector3.RIGHT, PI))
	t.cylinder(glow, 0.12, 0.19, 0.4, tip + Vector3.DOWN * 0.48, 8)
	t.ball(metal, 0.12, tip + Vector3.DOWN * 0.7, Vector3(1.0, 0.7, 1.0), 6)  # coord-ok: a size
	var drawn := Node3D.new()
	for part: Array in [["Post", post], ["Arm", t]]:
		var built: ToyMesh = part[1]
		var one := MeshInstance3D.new()
		one.name = part[0]
		one.mesh = built.mesh()
		drawn.add_child(one)
	return drawn


static func _scroll(t: ToyMesh, at: Vector3, r: float, metal: Material) -> void:
	var line := PackedVector3Array()
	for k in 15:
		var a := k * 0.6
		var out := r * (1.0 - k / 16.0)
		line.append(at + Vector3(0.0, sin(a) * out, cos(a) * out))
	t.tube(metal, line, 0.03, 4)
