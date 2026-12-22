class_name DogStage
extends SubViewportContainer
## The patch of pavement a dog stands on while you choose one
## (docs/specs/dog-picker.md): its own small world, so nothing in the walk
## moves for it. Each dog is built the first time it is looked at and kept.

const SPIN := 0.35  # rad/s
const FROM := 2.55  # rad, facing you a little side on
const EYE := Vector3(0.0, 0.78, 3.3)
const AIM := Vector3(-0.62, 0.24, 0.0)  # m left of the dog, who stands on the right
const FOV := 26.0
const WALL := Color("#d9a27c")
const PLINTH := Color("#a5765a")
const WALL_AT := -2.6  # m behind the dog
const PRANCE := 1.1  # s a picked dog trots on the spot
const PRANCE_SPEED := 2.6
const SUN_YAW := 1.42  # rad, the light brought round to the dog's face
const TILE := 0.42  # m, a panot under her
const SHADE := Color("#1d2c52")
const POP := 9.0  # 1/s, how fast a new dog arrives at her size

var _vp: SubViewport
var _dogs: Dictionary[String, DogBody] = {}
var _turn: Node3D
var _shown := ""
var _known := true
var _known_dogs: Dictionary[String, bool] = {}
var _shadow: StandardMaterial3D
var _prance := 0.0
var _hid_3d := false
var _on := false


func _init() -> void:
	stretch = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _exit_tree() -> void:
	hide_stage()


## Shows the stage and stops drawing the walk behind it.
func show_stage() -> void:
	_build()
	visible = true
	if not _on and is_inside_tree():
		_on = true
		_hid_3d = not get_viewport().disable_3d
		get_viewport().disable_3d = true


func hide_stage() -> void:
	visible = false
	if _on:
		_on = false
		if _hid_3d and is_inside_tree():
			get_viewport().disable_3d = false


## Puts breed `id` on the stage, facing you; only the shape of one not met.
func present(id: String, known := true) -> void:
	_build()
	if id == _shown and known == _known:
		return
	if not _dogs.has(id):
		var dog := DogBody.new()
		_turn.add_child(dog)
		dog.build(id)
		_dogs[id] = dog
	elif known and not _known_dogs.get(id, true):
		_dogs[id].build(id)
	_known_dogs[id] = known
	_known = known
	if not known:
		_shade(_dogs[id])
	for k in _dogs:
		_dogs[k].visible = k == id
	_shown = id
	_prance = 0.0
	_turn.rotation.y = FROM
	_turn.scale = Vector3.ONE * 0.88
	_dogs[id].tick(0.0)


func _shade(n: Node) -> void:
	if _shadow == null:
		_shadow = StandardMaterial3D.new()
		_shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shadow.albedo_color = SHADE
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).material_override = _shadow
	for c in n.get_children():
		_shade(c)


## She has been picked, and is pleased about it.
func prance() -> void:
	_prance = PRANCE


func shown() -> DogBody:
	return _dogs.get(_shown)


func _process(delta: float) -> void:
	if visible:
		advance(delta)


func advance(dt: float) -> void:
	var dog := shown()
	if dog == null:
		return
	_turn.rotation.y += SPIN * dt
	_turn.scale = _turn.scale.lerp(Vector3.ONE, 1.0 - exp(-POP * dt))
	_prance = maxf(_prance - dt, 0.0)
	dog.speed = PRANCE_SPEED if _prance > 0.0 else 0.0
	dog.tick(dt)


func _build() -> void:
	if _vp != null:
		return
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	add_child(_vp)
	var look := Look.new()
	_vp.add_child(look)
	var opts: Dictionary[String, String] = {"lens": "off", "light": "day"}
	look.setup(opts, null)
	look.rotation.y = SUN_YAW
	var camera := Camera3D.new()
	camera.fov = FOV
	var at := EYE + Vector3(AIM.x, 0.0, 0.0)
	camera.transform = Transform3D(Basis.looking_at(AIM - at, Vector3.UP), at)
	_vp.add_child(camera)
	camera.current = true
	var ground := PlaneMesh.new()
	ground.size = Vector2(24.0, 12.0)
	var panot := ShaderMaterial.new()
	panot.shader = BarriStyle.PANOT_SHADER
	panot.set_shader_parameter("tile_size", TILE)
	_mesh(ground, panot, Vector3.ZERO)
	var wall := BoxMesh.new()
	wall.size = Vector3(24.0, 8.0, 0.2)
	_mesh(wall, _paint(WALL), Vector3(0.0, 4.0, WALL_AT))
	var plinth := BoxMesh.new()
	plinth.size = Vector3(24.0, 0.7, 0.28)
	_mesh(plinth, _paint(PLINTH), Vector3(0.0, 0.35, WALL_AT))
	_turn = Node3D.new()
	_vp.add_child(_turn)


func _mesh(mesh: Mesh, mat: Material, at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	_vp.add_child(mi)


static func _paint(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.9
	return m
