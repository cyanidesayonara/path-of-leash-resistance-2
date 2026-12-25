class_name KiteFlyer
extends RefCounted
## The man on the other end of the kite (docs/specs/kite.md): a local in a
## green and black hooped shirt, leaning back on two handles. Like
## WorksFurniture: one mesh inside its collider. The kite and its lines are
## the view's (view/kite_view.gd), tied to his HANDS.

const KIND := "kite_man"
## Where he holds the handles, from his feet; he faces -z.
const HANDS: Array[Vector3] = [Vector3(-0.17, 1.24, -0.27), Vector3(0.17, 1.24, -0.27)]
const GREEN := Color("#1f8a5b")
const BLACK := Color("#24262a")
const SHORTS := Color("#c9b98f")
const SKIN := Color("#c08a62")
const HAIR := Color("#4a3324")
const CAP := Color("#e8dcc0")
const SOLE := Color("#d9583b")
const HOOPS := 6


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if s.kind.id != KIND:
		return null
	if not meshes.has(KIND):
		var t := ToyMesh.new()
		_man(t, Vector3.DOWN * s.half.y, cache)
		meshes[KIND] = t.mesh()
	return meshes[KIND]


static func _man(t: ToyMesh, foot: Vector3, cache: Dictionary[String, Material]) -> void:
	var green := ToyMesh.paint(cache, "_kite_green", GREEN, 0.9)
	var black := ToyMesh.paint(cache, "_kite_black", BLACK, 0.9)
	var shorts := ToyMesh.paint(cache, "_kite_shorts", SHORTS, 0.9)
	var skin := ToyMesh.paint(cache, "_kite_skin", SKIN, 0.8)
	var hair := ToyMesh.paint(cache, "_kite_hair", HAIR, 0.8)
	var cap := ToyMesh.paint(cache, "_kite_cap", CAP, 0.85)
	var sole := ToyMesh.paint(cache, "_kite_sole", SOLE, 0.8)
	for x: float in [-1.0, 1.0]:
		# feet well forward: he hangs on it
		var hip := foot + Vector3(x * 0.09, 0.84, 0.1)
		var knee := foot + Vector3(x * 0.12, 0.46, -0.04)
		var ankle := foot + Vector3(x * 0.14, 0.09, -0.1)
		t.tube(shorts, PackedVector3Array([hip, knee]), 0.095, 9)
		t.tube(skin, PackedVector3Array([knee, ankle]), 0.055, 8)
		t.box(sole, Vector3(0.1, 0.07, 0.24), ankle + Vector3(0.0, -0.05, -0.04))  # coord-ok: a size
		var shoulder := foot + Vector3(x * 0.19, 1.34, 0.12)
		var elbow := foot + Vector3(x * 0.24, 1.16, -0.06)
		t.tube(green, PackedVector3Array([shoulder, elbow]), 0.055, 7)
		var hand := foot + HANDS[0 if x < 0.0 else 1]
		t.tube(skin, PackedVector3Array([elbow, hand]), 0.038, 7)
		t.ball(skin, 0.05, hand, Vector3.ONE, 8)
		t.box(black, Vector3(0.03, 0.17, 0.03), hand)  # coord-ok: a size
	for k in HOOPS:
		var up := 0.88 + 0.5 * k / (HOOPS - 1)
		var wide := 0.165 + 0.035 * sin(PI * (k + 1) / (HOOPS + 1))
		var at := foot + Vector3(0.0, up, 0.1 + 0.02 * k / HOOPS)
		var squash := Vector3(1.05, 0.42, 0.78)  # coord-ok: a size
		t.ball(green if k % 2 == 0 else black, wide, at, squash, 12)
	var head := foot + Vector3(0.0, 1.58, 0.13)  # coord-ok: a size
	t.ball(skin, 0.12, head, Vector3.ONE, 14)
	t.ball(hair, 0.126, head + Vector3(0.0, 0.01, 0.025), Vector3.ONE, 14)  # coord-ok: a size
	var brim := Vector3(1.02, 0.72, 1.02)  # coord-ok: a size
	t.ball(cap, 0.128, head + Vector3.UP * 0.045, brim, 14)
	t.box(cap, Vector3(0.16, 0.018, 0.12), head + Vector3(0.0, 0.06, -0.15))  # coord-ok: a size
