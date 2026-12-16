class_name DogCollar
extends RefCounted
## A dog's collar and its tag, hung under the chin. Millie's is red with a
## yellow tag (the series identity, decision 30; Santtu, 2026-12-16: always
## red for now). A second player's dog wears that player's colour, as their
## leash does.

const MILLIE := Color("#b82924")
const SECOND := RopeView.COLORS[1]
const TAG := Color("#f5c518")
## Where the tag hangs, off the collar's centre: in front of the chest,
## under the chin, clear of the head and the body.
const TAG_DROP := Vector3(0.0, -0.11, -0.16)
const ROUGHNESS := 0.7


## The collar's colour for the `index`th dog (0 is Millie).
static func colour(index: int) -> Color:
	return MILLIE if index == 0 else SECOND


## Builds the collar round a neck of `radius` at `at`, and its tag below,
## on `root`.
static func build(root: Node3D, index: int, radius: float, at: Vector3) -> void:
	var ring := CylinderMesh.new()
	ring.top_radius = radius * 0.92
	ring.bottom_radius = radius * 0.96
	ring.height = 0.07
	_part(root, "Collar", ring, colour(index), at)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.035
	disc.bottom_radius = 0.035
	disc.height = 0.012
	_part(root, "Tag", disc, TAG, at + TAG_DROP)


static func _part(root: Node3D, label: String, mesh: Mesh, col: Color, at: Vector3) -> void:
	var m := MeshInstance3D.new()
	m.name = label
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = ROUGHNESS
	m.material_override = mat
	m.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at)
	root.add_child(m)
