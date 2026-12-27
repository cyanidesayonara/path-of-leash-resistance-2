class_name Umbrellas
extends MultiMeshInstance3D
## What people do about the rain (docs/specs/weather.md, Rain): most of those
## on their feet put an umbrella up, and take it down when it stops. Sitting
## ones have the terrace's parasol. Reads CrowdView and WeatherView.

const HAVE_ONE := 0.8  # of the people
const RADIUS := 0.56  # m
const RISE := 0.24  # m from its edge to its top
const RIBS := 8
const HAND := Vector3(0.19, 2.02, -0.1)  # m, its edge over the feet of whom it shelters
const POLE := 1.02  # m of it under the edge
const LEAN := 0.09  # rad, on the shoulder
const POLE_COLOR := Color("#2c2a2e")
const COLORS: Array[Color] = [
	Color("#2f3b5c"),
	Color("#d9473f"),
	Color("#2f3b5c"),
	Color("#f0b83a"),
	Color("#2f8f8a"),
	Color("#4a4650"),
	Color("#e58aa5"),
	Color("#efe7d6"),
]

var _crowd: CrowdView
var _weather: WeatherView


static func open(crowd: CrowdView, weather: WeatherView) -> Umbrellas:
	var u := Umbrellas.new()
	u.name = "Umbrellas"
	u._crowd = crowd
	u._weather = weather
	u.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	u.multimesh = MultiMesh.new()
	u.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	u.multimesh.use_colors = true
	u.multimesh.mesh = sewn()
	u.multimesh.instance_count = crowd.places().size()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.5
	u.material_override = mat
	crowd.add_child(u)
	return u


func _process(_delta: float) -> void:
	visible = _weather.share > 0.01
	if not visible:
		return
	var n := 0
	var people := _crowd.places()
	for i in people.size():
		if not has_one(i) or _crowd.sits(i):
			continue
		MeshSpots.put(multimesh, n, held(people[i], _weather.share))
		multimesh.set_instance_color(n, COLORS[(i * 5 + 1) % COLORS.size()])
		n += 1
	multimesh.visible_instance_count = n


static func has_one(i: int) -> bool:
	return fposmod(i * 0.618 + 0.3, 1.0) < HAVE_ONE


## The umbrella of whoever stands at `who`, `up` of the way open.
static func held(who: Transform3D, up: float) -> Transform3D:
	var shut := lerpf(0.12, 1.0, up)
	var lean := Basis(Vector3.BACK, LEAN) * Basis.from_scale(Vector3(shut, 1.0, shut))
	return who * Transform3D(lean, HAND)


## A canopy of eight panels, dipping between the ribs, on a pole.
static func sewn() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := Vector3(0.0, RISE, 0.0)
	for k in RIBS:
		st.set_color(Color.WHITE if k % 2 == 0 else Color(0.86, 0.86, 0.88))
		var a := TAU * k / RIBS
		var b := TAU * (k + 1) / RIBS
		var hem := _out((a + b) * 0.5, RADIUS * 0.86, 0.035)
		var a1 := _out(a, RADIUS * 0.6, RISE * 0.72)
		var b1 := _out(b, RADIUS * 0.6, RISE * 0.72)
		var a2 := _out(a, RADIUS, 0.0)
		var b2 := _out(b, RADIUS, 0.0)
		for p: Vector3 in [tip, b1, a1, a1, hem, a2, a1, b1, hem, b1, b2, hem]:
			st.set_normal(Vector3(p.x, 0.5, p.z).normalized())
			st.add_vertex(p)
	st.set_color(POLE_COLOR)
	for k in 5:
		var a := TAU * k / 5.0
		var b := TAU * (k + 1) / 5.0
		for p: Vector2 in [
			Vector2(a, 1), Vector2(b, 1), Vector2(a, 0), Vector2(b, 1), Vector2(b, 0), Vector2(a, 0)
		]:
			st.set_normal(_out(p.x, 1.0, 0.0))
			st.add_vertex(_out(p.x, 0.012, lerpf(-POLE, RISE + 0.05, p.y)))
	st.index()
	return st.commit()


static func _out(turn: float, reach: float, up: float) -> Vector3:
	return Vector3(cos(turn) * reach, up, sin(turn) * reach)
