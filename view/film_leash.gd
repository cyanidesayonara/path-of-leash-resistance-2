class_name FilmLeash
extends MeshInstance3D
## The leash in a film (docs/specs/cutscenes.md): hung between the points it
## is given, sagging by the slack it has left. No rope sim: a film says where
## a leash is held.

const LEASH_LENGTH := 1.8  # m, as the walk's rope at rest
const LEASH_RADIUS := 0.016
const LEASH_SAMPLES := 10  # per span between points
const FLOOR_CLEAR := 0.02  # m, the lowest a sagging leash hangs

var _mat: StandardMaterial3D
var _drawn := ArrayMesh.new()
var _index := PackedInt32Array()
var _pos := PackedVector3Array()
var _nor := PackedVector3Array()


func _init() -> void:
	mesh = _drawn
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = RopeView.COLORS[0]
	_mat.roughness = 0.6


## The leash's center line through `points`, sagging between each two by
## its share of the slack, never through the floor.
static func line(points: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	if points.size() < 2:
		return out
	var total := 0.0
	for i in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
	var slack := maxf(LEASH_LENGTH - total, 0.0)
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var span := a.distance_to(b)
		# a parabola of span s and depth d is s + 8d²/3s long
		var depth := sqrt(3.0 * span * slack * span / maxf(total, 1e-6) / 8.0)
		for j in LEASH_SAMPLES + (1 if i == points.size() - 2 else 0):
			var u := Cutscene.num(j) / LEASH_SAMPLES
			var p := a.lerp(b, u) + Vector3.DOWN * depth * 4.0 * u * (1.0 - u)
			p.y = maxf(p.y, FLOOR_CLEAR)
			out.append(p)
	return out


func draw(points: PackedVector3Array) -> void:
	var center := line(points)
	visible = center.size() >= 2
	if not visible:
		return
	var n := center.size() * RopeView.SIDES
	if _pos.size() != n:
		_pos.resize(n)
		_nor.resize(n)
		_index = RopeView.tube_index(center.size(), RopeView.SIDES)
	RopeView.write_tube(center, LEASH_RADIUS, _pos, _nor)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _pos
	arrays[Mesh.ARRAY_NORMAL] = _nor
	arrays[Mesh.ARRAY_INDEX] = _index
	_drawn.clear_surfaces()
	_drawn.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_drawn.surface_set_material(0, _mat)
