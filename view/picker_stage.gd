class_name PickerStage
extends SubViewportContainer
## The patch of pavement somebody stands on while you choose them (DogStage,
## HumanStage): its own small world, so nothing in the walk moves for it.

const SPIN := 0.35  # rad/s
const FOV := 26.0
const WALL := Color("#d9a27c")
const PLINTH := Color("#a5765a")
const WALL_AT := -2.6  # m behind them
const SUN_YAW := 1.42  # rad, the light brought round to the face
const POP := 9.0  # 1/s, how fast a new one arrives at their size

var _vp: SubViewport
var _camera: Camera3D
var _turn: Node3D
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


func _process(delta: float) -> void:
	if visible:
		advance(delta)


func advance(dt: float) -> void:
	_turn.rotation.y += SPIN * dt
	_turn.scale = _turn.scale.lerp(Vector3.ONE, 1.0 - exp(-POP * dt))


## Puts the camera at `eye`, looking at `aim`; both are from the one who
## stands there, and an aim to the left puts them on the right.
func _frame(eye: Vector3, aim: Vector3) -> void:
	var at := eye + Vector3(aim.x, 0.0, 0.0)
	_camera.transform = Transform3D(Basis.looking_at(aim - at, Vector3.UP), at)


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
	_camera = Camera3D.new()
	_camera.fov = FOV
	_vp.add_child(_camera)
	_camera.current = true
	var ground := PlaneMesh.new()
	ground.size = Vector2(24.0, 12.0)
	var panot := ShaderMaterial.new()
	panot.shader = Paving.PANOT_SHADER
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
