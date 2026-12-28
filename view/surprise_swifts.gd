class_name SurpriseSwifts
extends Surprise
## Swifts low down the street, screaming, as they do on a summer evening: from
## behind the dog, over her and away round the next corner.

const COUNT := 9
const HIGH := 5.6  # m over her, and over the camera
const SPEED := 17.0  # m/s
const STRIDE := 2.0  # m between two points of their way
const BACK := 12  # strides it starts behind her
const ON := 22  # and goes on past her
const FEWEST := 17  # strides, or it is no street
const BERTH := 1.7  # m from the walls
const APART := Vector3(1.0, 0.7, 1.5)  # m, one from another: aside, up and behind
const FLAP := 9.0  # beats a second
const DARK := Color("#262430")

var way := PackedVector3Array()
var birds: MultiMesh
var gone := 0.0  # m

var _aside: Array[Vector3] = []


func _init() -> void:
	birds = MultiMesh.new()
	birds.transform_format = MultiMesh.TRANSFORM_3D
	birds.mesh = _bird()
	birds.instance_count = COUNT
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = birds
	mi.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	add_child(mi)


func start(dog: Vector3, heading: Vector3, _balcony: Transform3D) -> bool:
	var ahead := _walk(dog + Vector3.UP * HIGH, heading, ON)
	var behind := _walk(dog + Vector3.UP * HIGH, -heading, BACK)
	behind.reverse()
	way = behind + ahead.slice(1)
	if way.size() < FEWEST:
		return false
	gone = 0.0
	_aside.clear()
	for i in COUNT:
		var roll := Vector3(rng.randf() - 0.5, rng.randf() - 0.5, i + rng.randf())
		_aside.append(roll * APART * Vector3(2.0, 2.0, 1.0))
	tell("swifts", dog + Vector3.UP * HIGH)
	return true


func step(dt: float, _dogs: Array[DogSim]) -> bool:
	gone += SPEED * dt
	var last := (way.size() - 1) * STRIDE
	for i in COUNT:
		var s := gone - _aside[i].z
		if s <= 0.0 or s >= last:
			MeshSpots.put(birds, i, Transform3D(Basis.from_scale(Vector3.ZERO), way[0]))
			continue
		MeshSpots.put(birds, i, spot(s, _aside[i], i))
	return gone < last + COUNT * APART.z + 2.0


## A bird `s` m along the way, off it by `aside`.
func spot(s: float, aside: Vector3, i: int) -> Transform3D:
	var a := along(s - 0.5)
	var b := along(s + 0.5)
	var on := (b - a).normalized()
	var turn := on.cross((along(s + 3.0) - b).normalized()).y
	var facing := Basis.looking_at(on, Vector3.UP) * Basis(Vector3.FORWARD, -turn * 1.6)
	var beat := 0.8 + 0.2 * sin(s / SPEED * TAU * FLAP + i * 1.7)
	var weave := 0.35 * sin(s * 0.35 + i)
	var at := along(s) + facing.x * (aside.x + weave) + Vector3.UP * aside.y
	return Transform3D(facing * Basis.from_scale(Vector3(beat, 1.0, 1.0)), at)


func along(s: float) -> Vector3:
	var u := clampf(s / STRIDE, 0.0, way.size() - 1.001)
	var i := int(u)
	var before := way[maxi(i - 1, 0)]
	var after := way[mini(i + 2, way.size() - 1)]
	return way[i].cubic_interpolate(way[i + 1], before, after, u - i)


## The street from `p` on, `heading` to begin with, turned by its walls.
func _walk(p: Vector3, heading: Vector3, strides: int) -> PackedVector3Array:
	var out := PackedVector3Array([p])
	var on := heading
	for _k in strides:
		var to := clear(p + on * STRIDE, BERTH)
		to.y = p.y
		var went := to - p
		if went.length() < STRIDE * 0.55:
			break  # a wall across it
		on = on.lerp(went.normalized(), 0.5).normalized()
		p = to
		out.append(p)
	return out


## A sickle with a forked tail, 0.5 m across; its beak at -z.
static func _bird() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var beak := Vector3(0.0, 0.0, -0.12)
	var tail := Vector3(0.0, 0.0, 0.1)
	for s: float in [-1.0, 1.0]:
		var bend := Vector3(s * 0.13, 0.025, -0.05)
		var tip := Vector3(s * 0.27, 0.0, 0.13)
		var root := Vector3(s * 0.035, 0.0, 0.03)
		var fork := Vector3(s * 0.05, 0.0, 0.19)
		for v: Vector3 in [beak, bend, root, bend, tip, root, beak, root, tail, tail, root, fork]:
			st.add_vertex(v)
	st.generate_normals()
	var paint := SkinMesh.flat(DARK, 0.9)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(paint)
	return st.commit()
