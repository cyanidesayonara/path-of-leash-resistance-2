class_name DracJet
extends MeshInstance3D
## The water El Drac spits: one rope of it from his mouth to where it lands,
## which gets there quickly and wobbles.

const RINGS := 16
const SIDES := 8
const ARC := 0.5  # m, how high it goes over the straight way
const SPEED := 26.0  # m/s
const COLOR := Color(0.62, 0.85, 0.94, 0.82)

var _far := 0.0
var _time := 0.0
var _index := RopeView.tube_index(RINGS, SIDES)


func _init() -> void:
	mesh = ArrayMesh.new()
	var m := SkinMesh.flat(COLOR, 0.08)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color(COLOR, 1.0).darkened(0.72)
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func play(on: bool, from: Vector3, to: Vector3, delta: float) -> void:
	visible = on
	if not on:
		_far = 0.0
		return
	_time += delta
	_far = minf(_far + SPEED * delta, from.distance_to(to))
	var share := _far / maxf(from.distance_to(to), 0.01)
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var along := (to - from).normalized()
	var side := along.cross(Vector3.UP).normalized()
	var up := side.cross(along)
	for i in RINGS:
		var u := float(i) / (RINGS - 1) * share
		var at := from.lerp(to, u) + Vector3.UP * ARC * 4.0 * u * (1.0 - u)
		var r := lerpf(0.06, 0.15, u) * (1.0 + 0.22 * sin(u * 34.0 - _time * 60.0))
		if i == RINGS - 1:
			r *= 0.3
		for s in SIDES:
			var a := TAU * s / SIDES
			var out := side * cos(a) + up * sin(a)
			pos.append(at + out * r)
			nor.append(out)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = nor
	arrays[Mesh.ARRAY_INDEX] = _index
	var tube: ArrayMesh = mesh
	tube.clear_surfaces()
	tube.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
