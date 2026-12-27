class_name SurprisePlane
extends Surprise
## A paper plane off a balcony. It goes round over the street, lower every time,
## turns away from the walls and lies where it lands for a while.

const SPEED := 3.4  # m/s
const SINKS := 0.62  # m/s
const TURNS := 0.75  # rad/s
const LIES := 9.0  # s
const LONG := 0.62  # m, a sheet of newspaper
const RAIL := 1.3  # m over the balcony's floor
const PAPER := Color("#f7f3e8")

var at := Vector3.ZERO
var down := -1.0  # s since it landed, under 0 in the air

var _yaw := 0.0
var _turn := 0.0
var _t := 0.0
var _plane: MeshInstance3D


func _init() -> void:
	_plane = SkinMesh.part(self, _folded(), null)


func from_balcony() -> bool:
	return true


func start(_dog: Vector3, _heading: Vector3, balcony: Transform3D) -> bool:
	at = balcony * Vector3(0.0, RAIL, 0.5)
	var out := balcony.basis.z
	_yaw = atan2(-out.x, -out.z)
	_turn = TURNS * (1.0 if rng.randf() < 0.5 else -1.0)
	_t = 0.0
	down = -1.0
	return true


func step(dt: float, _dogs: Array[DogSim]) -> bool:
	_t += dt
	if down >= 0.0:
		down += dt
		_plane.scale = Vector3.ONE * (1.0 - smoothstep(LIES - 0.5, LIES, down))
		return down < LIES
	var swoop := sin(_t * 1.7)
	_yaw += _turn * dt * (0.6 + 0.5 * swoop)
	var on := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	at += (on * SPEED + Vector3.DOWN * SINKS * (1.0 + 0.8 * swoop)) * dt
	var out := clear(at, LONG)
	if out.distance_to(at) > 0.001 and _t > 0.6:
		var n := Vector3(out.x - at.x, 0.0, out.z - at.z).normalized()
		_yaw += signf(on.cross(n).y) * dt * 5.0  # round, before it hits
		at = Vector3(out.x, at.y, out.z)
	var floor_at := ground(at, -INF)
	if at.y <= floor_at + 0.05:
		at.y = floor_at + 0.05
		down = 0.0
	var pitch := 0.0 if down >= 0.0 else -0.12 - 0.2 * swoop
	var bank := 0.25 if down >= 0.0 else _turn * 0.5
	_plane.transform = Transform3D(Basis.from_euler(Vector3(pitch, _yaw, bank)), at)
	return at.y > floor_at - 1.0


## A dart: two wings and the keel you hold it by, its nose at -z.
static func _folded() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nose := Vector3(0.0, 0.0, -LONG * 0.5)
	var end := Vector3(0.0, 0.0, LONG * 0.5)
	var keel := Vector3(0.0, -0.13, LONG * 0.42)
	for s: float in [-1.0, 1.0]:
		var tip := Vector3(s * 0.25, 0.05, LONG * 0.5)
		for v: Vector3 in [nose, tip, end]:
			st.add_vertex(v)
	for v: Vector3 in [nose, end, keel]:
		st.add_vertex(v)
	st.generate_normals()
	var paper := SkinMesh.flat(PAPER, 0.9)
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(paper)
	return st.commit()
