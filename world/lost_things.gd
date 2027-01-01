class_name LostThings
extends RefCounted
## What lies buried in a barri (BuriedFind, docs/specs/buried-find.md), and
## the patch of loose earth over it: a low heap with clods on it.

const PATCH := "loose_earth"
const ITEMS: Array[String] = ["ham", "key", "bottle"]
const EARTH := Color("#8a6540")
const DARK := Color("#6d4e31")
const SAND := Color("#d8b47c")
const WET_SAND := Color("#bd9560")
const RIND := Color("#a8622f")
const FAT := Color("#f2dfbf")
const HOOF := Color("#2f2622")
const MEAT := Color("#a63c35")
const ROPE := Color("#d9c08a")
const BRASS := Color("#c99a3a")
const GLASS := Color("#4f9a6a")
const CORK := Color("#b98a55")
const PAPER := Color("#f5ead0")
## Clods, most of them round the foot: across, along, and how big.
const CLODS: Array[Vector3] = [
	Vector3(0.44, 0.2, 0.1),  # coord-ok: where and how big
	Vector3(-0.36, 0.34, 0.12),  # coord-ok: where and how big
	Vector3(-0.48, -0.12, 0.08),  # coord-ok: where and how big
	Vector3(0.1, -0.48, 0.11),  # coord-ok: where and how big
	Vector3(0.4, -0.3, 0.07),  # coord-ok: where and how big
	Vector3(0.14, 0.46, 0.075),  # coord-ok: where and how big
	Vector3(-0.3, -0.38, 0.06),  # coord-ok: where and how big
	Vector3(0.05, 0.12, 0.09),  # coord-ok: where and how big
]
## The heap, lumps run together: across, along, how big, how high.
const LUMPS: Array[Vector4] = [
	Vector4(0.0, 0.0, 0.36, 0.5),  # coord-ok: where, how big and how high
	Vector4(0.2, 0.1, 0.27, 0.46),  # coord-ok: where, how big and how high
	Vector4(-0.2, 0.14, 0.28, 0.4),  # coord-ok: where, how big and how high
	Vector4(-0.1, -0.2, 0.29, 0.44),  # coord-ok: where, how big and how high
	Vector4(0.16, -0.18, 0.22, 0.38),  # coord-ok: where, how big and how high
]


## The heap of a patch, or null for any other solid. Sand on a beach.
static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if s.kind.id != PATCH:
		return null
	var key := "%s %s" % [PATCH, s.variant]
	if not meshes.has(key):
		var sandy := s.variant == "bottle"
		var t := ToyMesh.new()
		_heap(
			t,
			Vector3.DOWN * s.half.y,
			ToyMesh.paint(cache, "_loose_%s" % sandy, SAND if sandy else EARTH, 1.0),
			ToyMesh.paint(cache, "_clod_%s" % sandy, WET_SAND if sandy else DARK, 1.0)
		)
		meshes[key] = t.mesh()
	return meshes[key]


static func _heap(t: ToyMesh, foot: Vector3, loose: Material, clod: Material) -> void:
	for l in LUMPS:
		t.ball(loose, l.z, foot + Vector3(l.x, 0.0, l.y), Vector3(1.0, l.w, 0.92), 9)
	for k in CLODS.size():
		var c := CLODS[k]
		var up := 0.14 if Vector2(c.x, c.y).length() < 0.2 else c.z * 0.2
		var mat := clod if k % 3 == 0 else loose
		t.ball(mat, c.z, foot + Vector3(c.x, up, c.y), Vector3(1.0, 0.7, 0.85), 5)  # coord-ok: a shape


## The thing itself, standing on its foot.
static func item_mesh(item: String, cache: Dictionary[String, Material]) -> Mesh:
	var t := ToyMesh.new()
	match item:
		"ham":
			_ham(t, cache)
		"key":
			_key(t, cache)
		"bottle":
			_bottle(t, cache)
	return t.mesh()


## A whole cured ham, hoof up, the cut side showing.
static func _ham(t: ToyMesh, cache: Dictionary[String, Material]) -> void:
	var rind := ToyMesh.paint(cache, "_ham_rind", RIND, 0.55)
	var leg := PackedVector2Array(
		[
			Vector2(0.0, 0.0),
			Vector2(0.11, 0.02),
			Vector2(0.17, 0.12),
			Vector2(0.16, 0.24),
			Vector2(0.1, 0.38),
			Vector2(0.05, 0.5),
			Vector2(0.045, 0.6),
			Vector2(0.0, 0.61)
		]
	)
	t.lathe(rind, leg, Vector3.ZERO, 14)
	t.cylinder(ToyMesh.paint(cache, "_ham_hoof", HOOF, 0.5), 0.05, 0.03, 0.09, Vector3.UP * 0.64, 8)
	var cut := Basis(Vector3.RIGHT, PI * 0.5)
	var face := Vector3(0.0, 0.17, 0.125)  # coord-ok: a model
	t.cylinder(ToyMesh.paint(cache, "_ham_fat", FAT, 0.6), 0.125, 0.11, 0.05, face, 14, cut)
	face.z += 0.03
	t.cylinder(ToyMesh.paint(cache, "_ham_meat", MEAT, 0.5), 0.09, 0.085, 0.012, face, 14, cut)
	var loop := PackedVector3Array()
	for k in 9:
		var a := TAU * k / 8.0
		loop.append(Vector3(sin(a) * 0.07, 0.68 + (1.0 - cos(a)) * 0.07, 0.0))
	t.tube(ToyMesh.paint(cache, "_ham_rope", ROPE, 0.9), loop, 0.012)


## An old door key as long as a dog's head, its bit down.
static func _key(t: ToyMesh, cache: Dictionary[String, Material]) -> void:
	var brass := ToyMesh.paint(cache, "_key_brass", BRASS, 0.35, 0.7)
	var bow := PackedVector3Array()
	for k in 13:
		var a := TAU * k / 12.0
		bow.append(Vector3(sin(a) * 0.11, 0.52 - cos(a) * 0.11, 0.0))
	t.tube(brass, bow, 0.026, 8)
	t.cylinder(brass, 0.026, 0.026, 0.42, Vector3.UP * 0.21, 10)
	t.cylinder(brass, 0.045, 0.045, 0.035, Vector3.UP * 0.38, 10)
	t.box(brass, Vector3(0.11, 0.05, 0.032), Vector3(0.07, 0.05, 0.0))  # coord-ok: a model
	t.box(brass, Vector3(0.08, 0.045, 0.032), Vector3(0.055, 0.13, 0.0))  # coord-ok: a model


## A corked green bottle, a rolled letter showing at its neck.
static func _bottle(t: ToyMesh, cache: Dictionary[String, Material]) -> void:
	var glass := ToyMesh.paint(cache, "_bottle_glass", GLASS, 0.12)
	var side := PackedVector2Array(
		[
			Vector2(0.0, 0.0),
			Vector2(0.1, 0.0),
			Vector2(0.11, 0.03),
			Vector2(0.11, 0.3),
			Vector2(0.09, 0.37),
			Vector2(0.04, 0.43),
			Vector2(0.038, 0.54),
			Vector2(0.048, 0.555),
			Vector2(0.0, 0.56)
		]
	)
	t.lathe(glass, side, Vector3.ZERO, 14)
	t.cylinder(
		ToyMesh.paint(cache, "_bottle_cork", CORK, 0.9), 0.032, 0.036, 0.06, Vector3.UP * 0.58, 8
	)
	var paper := ToyMesh.paint(cache, "_bottle_paper", PAPER, 0.8)
	t.cylinder(paper, 0.113, 0.113, 0.15, Vector3.UP * 0.17, 14)
	t.cylinder(
		ToyMesh.paint(cache, "_bottle_seal", MEAT, 0.5),
		0.03,
		0.03,
		0.012,
		Vector3(0.0, 0.17, 0.115),  # coord-ok: a model
		8,
		Basis(Vector3.RIGHT, PI * 0.5)
	)
