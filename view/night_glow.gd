class_name NightGlow
extends Node3D
## What the lamps do after dark (docs/specs/night.md): every lamp of the barri
## has a pool on the pavement and a halo, painted and cheap; the few nearest
## the player are real lights too, so whoever walks under one is lit by it. A
## phone lights the face that is always in it.

const REAL := 5  # lights at once: the web renderer lights a mesh by 8 at most
const REACH := 9.5  # m
const ENERGY := 2.6
const FULL := 11.0  # m from the player a real light is at its brightest
const NONE := 19.0  # m, and out
const POOL := 4.6  # m
const WALL_POOL := 2.6
const LIT_POOL := 1.7
const HALO := 1.5  # m
## Statues lit from the ground.
const LIT_UP := ["big_cat", "fountain", "casteller_bronze", "admiral", "dragon"]
const LIFT := 0.035  # m over the pavement
const WARM := Color("#ffc27a")
const PHONES := "phones"
const PHONE_COLOR := Color("#a8d0ff")
const PHONE_ENERGY := 0.5
const PHONE_REACH := 1.5
const SHADER := preload("res://view/shaders/night_glow.gdshader")

## Where each lamp's light is, and the ground under it.
var heads := PackedVector3Array()
var feet := PackedFloat32Array()
var strength := 0.0

var _wide := PackedFloat32Array()  # m, each pool's half width
var _paint: Array[ShaderMaterial] = []
var _drawn: Array[MultiMeshInstance3D] = []
var _lights: Array[OmniLight3D] = []


func bind(greybox: Node3D, layout: Layout, style: BarriStyle) -> void:
	for s in layout.solids:
		if s.kind.id == "lamppost":
			_add(head_of(s, style), s.bottom(), POOL)
		elif s.variant == StringLights.VARIANT:
			var floor_y := s.center.y - s.half.y - StringLights.HANGS
			_add(s.center + Vector3.DOWN * StringLights.SAG, floor_y, WALL_POOL)
		elif s.kind.id in LIT_UP:  # from the ground, on either side
			for side: float in [-1.0, 1.0]:
				var off := Vector3(s.half.x * 0.35, 0.3, side * (s.half.z + 0.9))
				var foot := s.center + Vector3.DOWN * s.half.y
				_add(foot + off.rotated(Vector3.UP, s.yaw), s.bottom(), LIT_POOL)
	for n in greybox.find_children("LanternGlass", "MultiMeshInstance3D", true, false):
		var mmi: MultiMeshInstance3D = n
		var out := FacadeDetails.LANTERN_ARM * Vector3.BACK
		for i in mmi.multimesh.instance_count:
			var at := OcclusionFader.placed(mmi) * mmi.multimesh.get_instance_transform(i) * out
			_add(at, at.y - FacadeDetails.LANTERN_Y + 0.15, WALL_POOL)
	if heads.is_empty():
		return
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.0
	_draw_all(0, plane, _pool_at)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0
	_draw_all(1, quad, _halo_at)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.05
	cone.bottom_radius = 0.72
	cone.height = 1.0
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 20
	cone.rings = 1
	_draw_all(2, cone, _cone_at)
	for _k in mini(REAL, heads.size()):
		var light := OmniLight3D.new()
		light.omni_range = REACH
		light.light_color = WARM
		light.light_energy = 0.0
		light.visible = false
		add_child(light)
		_lights.append(light)
	set_strength(0.0)


## Where a lamppost's glass is (StreetFurniture's own shapes).
static func head_of(s: Solid, style: BarriStyle) -> Vector3:
	var at := s.center + Vector3.UP * (s.half.y - 0.2)
	if s.variant == "" and StreetFurniture.lamp_of(s, style) == "column":
		var yaw := float(absi(s.id.hash()) % 4) * PI * 0.5
		at += Basis(Vector3.UP, yaw).z * 1.2
	return at


## 0 by day, 1 at night; at dusk the lamps are on and hardly show.
func set_strength(share: float) -> void:
	strength = share
	for m in _paint:
		m.set_shader_parameter("strength", share)
	for d in _drawn:
		d.visible = share > 0.01
	for l in _lights:
		l.visible = share > 0.01


## Moves the real lights to the lamps nearest `focus`.
func update(focus: Vector3) -> void:
	if strength <= 0.01:
		return
	var near: Array[Vector2] = []  # distance, index
	for i in heads.size():
		var d := Vector2(heads[i].x - focus.x, heads[i].z - focus.z).length()
		if d < NONE:
			near.append(Vector2(d, i))
	near.sort()
	for k in _lights.size():
		var on := k < near.size()
		_lights[k].light_energy = 0.0
		if on:
			_lights[k].position = heads[int(near[k].y)] + Vector3.DOWN * 0.15
			_lights[k].light_energy = ENERGY * strength * smoothstep(NONE, FULL, near[k].x)
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group(PHONES):
		if n.get_node_or_null("NightGlow") == null:
			n.add_child(_phone_light())


func _phone_light() -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = "NightGlow"
	l.omni_range = PHONE_REACH
	l.light_color = PHONE_COLOR
	l.light_energy = PHONE_ENERGY
	l.position = Vector3(0.0, 0.05, 0.16)
	return l


func _add(head: Vector3, foot: float, wide: float) -> void:
	heads.append(head)
	feet.append(foot)
	_wide.append(wide)


func _pool_at(i: int) -> Transform3D:
	var at := Vector3(heads[i].x, feet[i] + LIFT + 0.0007 * (i % 9), heads[i].z)
	return Transform3D(Basis.from_scale(Vector3(_wide[i], 1.0, _wide[i])), at)


func _halo_at(i: int) -> Transform3D:
	var size := HALO if _wide[i] > WALL_POOL else HALO * 0.6 * minf(_wide[i] / WALL_POOL, 1.0)
	return Transform3D(Basis.from_scale(Vector3.ONE * size), heads[i])


func _cone_at(i: int) -> Transform3D:
	var tall := heads[i].y - feet[i]
	var wide := tall * (0.95 if _wide[i] > WALL_POOL else 0.6)
	var at := Vector3(heads[i].x, feet[i] + tall * 0.5, heads[i].z)
	return Transform3D(Basis.from_scale(Vector3(wide, tall, wide)), at)


func _draw_all(kind: int, mesh: PrimitiveMesh, place: Callable) -> void:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("kind", kind)
	m.render_priority = 1
	mesh.material = m
	_paint.append(m)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = heads.size()
	for i in heads.size():
		var at: Transform3D = place.call(i)
		mm.set_instance_transform(i, at)
		mm.set_instance_custom_data(i, Color(float(absi(hash(i * 7 + 3)) % 100) / 100.0, 0.0, 0.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_drawn.append(node)
