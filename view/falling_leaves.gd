class_name FallingLeaves
extends MultiMeshInstance3D
## Leaves coming down from the trees round the dog in autumn (docs/specs/
## weather.md, Seasons): each lets go of a crown, swings down and lies a moment
## before another lets go somewhere else.

const COUNT := 42
const NEAR := 26.0  # m
const FALL := Vector2(3.5, 6.5)  # s from the crown to the street
const LIES := 1.5  # s
const SWING := 0.55  # m
const CROWN := 2.0  # m round the trunk's top
const LEAF := Vector2(0.17, 0.21)  # m

var trees: Array[Vector4] = []  # a trunk's foot, and its height (w)
var _from: Array[Vector4] = []  # where it let go, and the street under it (w)
var _age := PackedFloat32Array()
var _time := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()


## Null where nothing falls: any other time of year, or no trees that turn.
static func open(layout: Layout, style: BarriStyle) -> FallingLeaves:
	if layout.season != Seasons.AUTUMN:
		return null
	var out := FallingLeaves.new()
	out.name = "FallingLeaves"
	for s in layout.solids:
		if s.kind.id == "tree" and BarriTrees.kind_of(s, style) in ["plane", "cherry"]:
			out.trees.append(Vector4(s.center.x, s.bottom(), s.center.z, s.top() - s.bottom()))
	if out.trees.is_empty():
		out.free()
		return null
	out._rng.seed = absi(layout.style.hash()) + 11
	out._grow()
	return out


func _grow() -> void:
	var quad := PlaneMesh.new()
	quad.size = LEAF
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.9
	quad.material = mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = COUNT
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in COUNT:
		multimesh.set_instance_color(i, Seasons.TURNED[i % Seasons.TURNED.size()])
		_from.append(Vector4(0.0, -100.0, 0.0, -100.0))
		_time.append(_rng.randf_range(FALL.x, FALL.y))
		_age.append(_time[i] + LIES * _rng.randf() - 0.01)  # each due soon, not all at once


func update(dt: float, dog: Vector3) -> void:
	var close: Array[Vector4] = []
	for i in COUNT:
		_age[i] += dt
		if _age[i] > _time[i] + LIES:
			if close.is_empty():
				close = _near(dog)
			if close.is_empty():
				continue
			_let_go(i, close[_rng.randi() % close.size()])
		MeshSpots.put(multimesh, i, _where(i))


func _near(dog: Vector3) -> Array[Vector4]:
	var out: Array[Vector4] = []
	for t in trees:
		if Vector2(t.x - dog.x, t.z - dog.z).length() < NEAR:
			out.append(t)
	return out


func _let_go(i: int, tree: Vector4) -> void:
	var a := _rng.randf() * TAU
	var out := CROWN * sqrt(_rng.randf())
	_from[i] = Vector4(
		tree.x + cos(a) * out,
		tree.y + tree.w * _rng.randf_range(0.85, 1.25),
		tree.z + sin(a) * out,
		tree.y
	)
	_time[i] = _rng.randf_range(FALL.x, FALL.y)
	_age[i] = 0.0


## Swinging from side to side, tipped the way it swings, and flat once down.
func _where(i: int) -> Transform3D:
	var f := _from[i]
	var k := clampf(_age[i] / _time[i], 0.0, 1.0)
	var swing := sin(_age[i] * 2.6 + i) * (1.0 - k * k)
	var tilt := cos(_age[i] * 2.6 + i) * 0.9 * (1.0 - smoothstep(0.92, 1.0, k))
	var at := Vector3(f.x + swing * SWING, lerpf(f.y, f.w + 0.02, k), f.z + 0.4 * k)
	return Transform3D(Basis(Vector3.UP, i * 2.4) * Basis(Vector3.RIGHT, tilt), at)
