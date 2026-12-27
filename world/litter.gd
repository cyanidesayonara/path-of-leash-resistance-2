class_name Litter
extends RefCounted
## What people throw away (docs/specs/street-life.md, Litter): loose props a
## dog, a human or the leash knocks about, each drawn within its collider.
## A little over life size, so that they read from the play camera. No brands.

const PAPER := Color("#ece5d6")
const STRIPE := Color("#c8553d")
const LID := Color("#4a4038")
const GREASE := Color("#a8773f")


## The mesh of a thrown away `s`, null for another kind.
static func mesh(s: Solid, cache: Dictionary[String, Material]) -> Mesh:
	var t := ToyMesh.new()
	var own := ToyMesh.paint(cache, "litter_" + s.kind.id, s.kind.color, 0.85)
	var h := s.half
	match s.kind.id:
		"paper_cup":
			_cup(t, own, cache, h)
		"food_box":
			_food_box(t, own, cache, h)
		"wrapper":
			own.roughness = 0.4
			own.metallic = 0.5
			t.ball(own, h.y, Vector3.ZERO, Vector3(0.8 * h.x / h.y, 0.9, 0.9 * h.z / h.y), 6)
			var ear := Vector3(h.x * 0.8, h.y * 0.5, h.z * 0.7)
			t.box(own, ear, Vector3(h.x * 0.5, 0.0, 0.0), Basis(Vector3.BACK, 0.4))
		"drink_can":
			own.roughness = 0.35
			own.metallic = 0.6
			var tin := ToyMesh.paint(cache, "_litter_tin", Color("#b9bcbd"), 0.35, 0.7)
			var lying := Basis(Vector3.RIGHT, PI * 0.5)
			t.cylinder(own, h.y * 0.95, h.y * 0.8, h.z * 1.7, Vector3.ZERO, 9, lying)
			t.cylinder(tin, h.y * 0.72, h.y * 0.72, h.z * 1.96, Vector3.ZERO, 9, lying)
		"paper_bag":
			t.box(
				own, Vector3(h.x * 1.9, h.y * 1.3, h.z * 1.2), Vector3(0, -h.y * 0.3, -h.z * 0.35)
			)
			var mouth := Vector3(h.x * 1.7, h.y * 0.6, h.z * 0.9)
			t.box(own, mouth, Vector3(0, -h.y * 0.4, h.z * 0.5), Basis(Vector3.UP, 0.12))
			var spot := ToyMesh.paint(cache, "_litter_grease", GREASE, 0.5)
			t.box(spot, Vector3(h.x, 0.004, h.z * 0.5), Vector3(0, h.y * 0.36, -h.z * 0.4))
		"pizza_box":
			t.box(own, Vector3(h.x * 2.0, h.y, h.z * 2.0), Vector3(0, -h.y * 0.5, 0))
			var label := ToyMesh.paint(cache, "_litter_stripe", STRIPE, 0.8)
			t.box(label, Vector3(h.x * 1.9, h.y * 0.8, h.z * 1.9), Vector3(0, h.y * 0.3, 0))
			t.box(own, Vector3(h.x * 1.5, h.y * 0.5, h.z * 1.5), Vector3(0, h.y * 0.7, 0))
		_:
			return null
	return t.mesh()


## On its side, its lid half off.
static func _cup(
	t: ToyMesh, own: Material, cache: Dictionary[String, Material], h: Vector3
) -> void:
	var lying := Basis(Vector3.RIGHT, PI * 0.5)
	var lid := ToyMesh.paint(cache, "_litter_lid", LID, 0.5)
	var band := ToyMesh.paint(cache, "_litter_stripe", STRIPE, 0.8)
	var low := Vector3(0, -h.y * 0.1, 0)
	t.cylinder(own, h.y * 0.62, h.y * 0.88, h.z * 1.6, low, 10, lying)
	t.cylinder(band, h.y * 0.76, h.y * 0.84, h.z * 0.5, low, 10, lying)
	t.cylinder(lid, h.y * 0.9, h.y * 0.84, h.z * 0.18, Vector3(0, 0, h.z * 0.88), 10, lying)


## Open, with a smear of sauce left in it.
static func _food_box(
	t: ToyMesh, own: Material, cache: Dictionary[String, Material], h: Vector3
) -> void:
	var tray := h.z * 1.05
	var at := Vector3(0, -h.y * 0.65, h.z * 0.45)
	t.box(own, Vector3(h.x * 1.9, h.y * 0.7, tray), at)
	var sauce := ToyMesh.paint(cache, "_litter_stripe", STRIPE, 0.8)
	t.box(sauce, Vector3(h.x * 1.4, 0.006, tray * 0.7), at + Vector3.UP * h.y * 0.35)
	var lid := Vector3(h.x * 1.9, h.y * 1.7, h.z * 0.16)
	t.box(own, lid, Vector3(0, -h.y * 0.05, -h.z * 0.35), Basis(Vector3.RIGHT, -0.45))
