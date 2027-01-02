class_name DogEye
extends Node3D
## One eye of a dog (docs/specs/dog-body.md, Eyes): a wet ball sunk in the sculpt's own
## lids, most of it iris, and an upper lid that comes down over it.

const IRIS := Color("#6b3f1e")
const LASH := Color("#1f1716")
const OUT := 0.5  # rad, how far the sockets turn out (tools/sculpt/dog.py, EYE_OUT)
const TIP := 0.16  # rad, the outer corner raised
const PUPIL_IN := 0.2  # rad, how far the pupils turn back in
const OPEN := 0.72  # rad, the lid at rest
const SHUT := -0.5
const PUPIL := 0.58  # rad

var _side := 1.0
var _wet: ShaderMaterial
var _lid: Node3D


## An eye of radius `r` for the dog of row `b`.
static func make(b: Dictionary, side: float, r: float) -> DogEye:
	var e := DogEye.new()
	e._side = side
	e.basis = (
		Basis(Vector3.UP, -side * OUT)
		* Basis(Vector3.RIGHT, TIP * 0.5)
		* Basis(Vector3.BACK, side * TIP)
	)
	var lid: Color = b.get("mask", b.get("lid", b["coat"]))
	var iris: Color = b.get("iris", IRIS)
	e._build(r, iris, lid)
	return e


## `wide` is 1 at rest, 0 shut; `gaze` is rad to the right and up; `slant` how far the
## lid comes down toward the nose, rad.
func look(gaze: Vector2, wide: float, slant := 0.0) -> void:
	_wet.set_shader_parameter("gaze", gaze + Vector2(-_side * PUPIL_IN, 0.0))
	_lid.rotation = Vector3(lerpf(SHUT, OPEN, wide), 0.0, _side * slant)


func _build(r: float, iris: Color, lid: Color) -> void:
	_wet = ShaderMaterial.new()
	_wet.shader = CatBody.EYEBALL
	_wet.set_shader_parameter("iris", iris)
	_wet.set_shader_parameter("iris_size", 1.14)
	_wet.set_shader_parameter("pupil", PUPIL)
	_part(self, "Ball", _ball(r, false), _wet)
	_lid = Node3D.new()
	add_child(_lid)
	_part(_lid, "Lid", _ball(r + 0.0009, true), SkinMesh.flat(lid, 0.85))
	var lash := TorusMesh.new()
	lash.inner_radius = r - 0.002
	lash.outer_radius = r + 0.0024
	lash.rings = 32
	lash.ring_segments = 8
	_part(_lid, "Lash", lash, SkinMesh.flat(LASH, 0.6))


static func _part(on: Node3D, label: String, mesh: Mesh, mat: Material) -> void:
	var mi := SkinMesh.part(on, mesh, mat)
	mi.name = label
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _ball(r: float, half: bool) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r if half else r * 2.0
	m.is_hemisphere = half
	m.radial_segments = 40
	m.rings = 12 if half else 24
	return m
