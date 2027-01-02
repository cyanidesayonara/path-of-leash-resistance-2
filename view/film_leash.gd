class_name FilmLeash
extends MeshInstance3D
## The leash in a film (docs/specs/cutscenes.md): hung between the points it
## is given, sagging by the slack it has left. No rope sim: a film says where
## a leash is held. With nobody's hand on it, its reel is at that end: in her mouth, on
## its hook or on the floor.

const LEASH_LENGTH := 1.8  # m, as the walk's rope at rest
const LEASH_RADIUS := 0.016
const LEASH_SAMPLES := 10  # per span between points
const LOOSE := 0.35  # m of cord a reel nobody holds lets hang
const ON_FLOOR := 0.3  # m, lower than this it lies on its side
const FLOOR_CLEAR := 0.02  # m, the lowest a sagging leash hangs

var reel: MeshInstance3D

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
	reel = _loose_reel()
	reel.visible = false
	add_child(reel)


## The leash's center line through `points`, sagging between each two by
## its share of the slack, never through the floor.
static func line(points: PackedVector3Array, most := LEASH_LENGTH) -> PackedVector3Array:
	var out := PackedVector3Array()
	if points.size() < 2:
		return out
	var total := 0.0
	for i in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
	var slack := maxf(most - total, 0.0)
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


static func _loose_reel() -> MeshInstance3D:
	var k := HumanLook.paints(HumanLook.worn[0], 0)
	var paints: Dictionary[String, Material] = {
		"reel": HumanBody.paint(Color("#2b2f38"), 0.4, 0.3),
		"accent": HumanBody.paint(HumanBody.color_of(k, "reel"), 0.4, 0.3),
	}
	var bits := HumanBody.parts_of(HumanBody.BITS, paints)
	for spare: String in bits:
		if spare != "Reel":
			bits[spare].free()
	return bits["Reel"]


## Puts the reel by itself at `at`, its handle there, held crosswise in a mouth that faces
## as `mouth` does; or nowhere, for somebody has it in their hand. Where its cord leaves.
func lay_reel(at: Vector3, loose: bool, mouth := Basis.IDENTITY) -> Vector3:
	reel.visible = loose
	if not loose:
		return at
	var way := mouth * Basis(Vector3.UP, PI * 0.5)
	if at.y < ON_FLOOR:
		way = Basis(Vector3.BACK, PI * 0.5)
	elif mouth == Basis.IDENTITY:
		way = Basis(Vector3.RIGHT, -0.9)
	reel.transform = Transform3D(way, at)
	return reel.transform * HumanBody.REEL_NOSE


## Through `points`, over the `dogs` who wear it.
func draw(points: PackedVector3Array, dogs: Array[DogBody] = []) -> void:
	var most := LEASH_LENGTH
	if reel.visible and points.size() >= 2:
		most = points[0].distance_to(points[points.size() - 1]) + LOOSE
	var center := line(points, most)
	visible = center.size() >= 2
	if not visible:
		return
	for dog in dogs:
		dog.wear_leash(center, LEASH_RADIUS)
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
