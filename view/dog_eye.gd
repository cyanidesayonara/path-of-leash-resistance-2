class_name DogEye
extends Node3D
## One eye of a dog (docs/specs/dog-body.md, Eyes). Millie's is a bright
## amber one under the black lid `DogBody` gives her; the others have a wet
## dark eye with lids in their own coat and a dark rim, that blink and narrow.

const RIM := Color("#241a18")
const IRIS := Color("#6b3f1e")
const TURNED := 0.55  # rad out from the nose
const OPEN := 0.8  # rad, the upper lid at rest
const SHUT := -0.2
const LOW_OPEN := -0.82
const PUPIL := 0.52  # rad

var _side := 1.0
var _wet: ShaderMaterial
var _top: Node3D
var _low: Node3D


## An eye of radius `r` for the dog of row `b`.
static func make(b: Dictionary, side: float, r: float) -> DogEye:
	var e := DogEye.new()
	e._side = side
	if b.has("mask"):
		e._amber(side, r)
	else:
		var big: float = b.get("eye", 1.0)
		var iris: Color = b.get("iris", IRIS)
		var lid: Color = b.get("lid", b["coat"])
		e._lidded(r * big, iris, lid)
	return e


## `wide` is 1 at rest, 0 shut; `gaze` is rad to the right and up.
func look(gaze: Vector2, wide: float) -> void:
	if _wet == null:
		scale.y = maxf(wide, 0.08)
		return
	_wet.set_shader_parameter("gaze", gaze + Vector2(-_side * TURNED * 0.45, 0.0))
	_top.rotation.x = lerpf(SHUT, OPEN, wide)
	_low.rotation.x = lerpf(SHUT, LOW_OPEN, minf(wide, 1.0))


func _amber(side: float, r: float) -> void:
	var white := SkinMesh.flat(DogShapes.EYE, 0.25)
	_part("White", _ball(r, true), white)
	var iris := _part("Iris", _ball(0.0262, true), SkinMesh.flat(DogShapes.IRIS, 0.2))
	iris.position = Vector3(side * 0.003, 0.0, -0.0075)
	var pupil := _part("Pupil", _ball(0.0135, true), SkinMesh.flat(DogShapes.INK, 0.3))
	pupil.position = Vector3(side * 0.006, 0.0, -0.0235)
	var glint := _part("Glint", _ball(0.005), white)
	glint.position = Vector3(side * 0.006 - 0.005, 0.008, -0.033)


func _lidded(r: float, iris: Color, lid: Color) -> void:
	rotation.y = -_side * TURNED
	_wet = ShaderMaterial.new()
	_wet.shader = CatBody.EYEBALL
	_wet.set_shader_parameter("iris", iris)
	_wet.set_shader_parameter("iris_size", 1.02)
	_wet.set_shader_parameter("pupil", PUPIL)
	_part("Ball", _ball(r, true), _wet)
	var skin := SkinMesh.flat(lid, 0.85)
	var ink := SkinMesh.flat(RIM, 0.55)
	for up: bool in [true, false]:
		var turned := Node3D.new()
		add_child(turned)
		var dome := _ball(r + (0.0022 if up else 0.0016), true)
		dome.is_hemisphere = true
		dome.height = dome.radius
		var shell := _part("Lid", dome, skin, turned)
		shell.rotation.x = 0.0 if up else PI
		var edge := TorusMesh.new()
		edge.inner_radius = r - 0.001
		edge.outer_radius = r + (0.0036 if up else 0.0026)
		edge.rings = 28
		edge.ring_segments = 6
		_part("Rim", edge, ink, turned)
		if up:
			_top = turned
		else:
			_low = turned
	look(Vector2.ZERO, 1.0)


func _part(label: String, mesh: Mesh, mat: Material, parent: Node3D = self) -> MeshInstance3D:
	var out := SkinMesh.part(parent, mesh, mat)
	out.name = label
	return out


static func _ball(r: float, fine := false) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 28 if fine else 12
	m.rings = 14 if fine else 6
	return m
