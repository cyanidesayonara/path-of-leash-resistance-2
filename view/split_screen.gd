class_name SplitScreen
extends Node
## The co-op dynamic split (docs/specs/camera.md, Co-op): while the shared
## camera's rig says the pairs are too far apart, each pair gets its own
## street-camera rig (in a dollhouse, its side camera) over a `PairSlice`,
## and the screen is cut by a line perpendicular to the line between them, so
## each half sits on the side its pair is on. Pair 1's half draws through a
## SubViewport over the main one;
## pair 0's half is the main camera itself, placed from its own rig. Both
## halves keep the shared camera's yaw, so neither player's controls turn
## when the screen splits or merges. No split in the overview or while a
## drive holds the camera.

## Seconds over which each half's camera slides its pair into the middle
## of its half after the split, and back to the middle when it merges.
const SLIDE_TIME := 0.35  # s
## How fast the cut turns to follow where the pairs are (half-life).
const TURN_HALF_LIFE := 0.15  # s
const LINE_PX := 2.0  # half the divider's width, in pixels
const LINE_COLOR := Color(0.07, 0.07, 0.09)

const SHADER := """
shader_type canvas_item;
uniform vec2 normal = vec2(1.0, 0.0);
uniform vec2 size = vec2(1280.0, 720.0);
uniform float line_px = 2.0;
uniform vec4 line_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
void fragment() {
	vec2 p = (UV - 0.5) * size;
	p.y = -p.y;
	float dist = dot(p, normal);
	if (abs(dist) < line_px) {
		COLOR = line_color;
	} else if (dist < 0.0) {
		COLOR = vec4(0.0);
	} else {
		COLOR = texture(TEXTURE, UV);
	}
}
"""

## True while the screen is cut in two.
var active := false
## Pair 1's camera, drawn into its half (null until bound).
var second: FollowCamera
## Unit direction on screen (x right, y up) from pair 0 to pair 1.
var normal := Vector2.RIGHT

var _rig0 := CameraRig.new()
var _slices: Array[PairSlice] = [PairSlice.new(), PairSlice.new()]
var _viewport: SubViewport
var _rect: TextureRect
var _material: ShaderMaterial
var _slide := 0.0
var _root: Viewport


## Builds pair 1's viewport and the overlay that shows its half, over
## `root`, the viewport the main camera draws into.
func bind(root: Viewport) -> void:
	_root = root
	_viewport = SubViewport.new()
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport.msaa_3d = root.msaa_3d
	_viewport.screen_space_aa = root.screen_space_aa
	_viewport.use_taa = root.use_taa
	_viewport.use_debanding = root.use_debanding
	_viewport.scaling_3d_mode = root.scaling_3d_mode
	_viewport.scaling_3d_scale = root.scaling_3d_scale
	_viewport.positional_shadow_atlas_size = root.positional_shadow_atlas_size
	_viewport.audio_listener_enable_3d = false
	add_child(_viewport)
	second = FollowCamera.new()
	_viewport.add_child(second)
	second.make_current()
	var layer := CanvasLayer.new()
	layer.layer = -1  # under every panel and line the game shows
	add_child(layer)
	_rect = TextureRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_rect.texture = _viewport.get_texture()
	var shader := Shader.new()
	shader.code = SHADER
	_material = ShaderMaterial.new()
	_material.shader = shader
	_material.set_shader_parameter("line_px", LINE_PX)
	_material.set_shader_parameter("line_color", LINE_COLOR)
	_rect.material = _material
	_rect.visible = false
	layer.add_child(_rect)


## The camera player `p` steers by: their own half's while split.
func camera_for(p: int, main: FollowCamera) -> FollowCamera:
	return second if active and p == 1 else main


## After the main camera's own step: cuts or joins the screen as its rig
## says, and places both halves. `holding` is false while a drive holds the
## camera at a fixed spot.
func update(world: SimWorld, main: FollowCamera, dt: float, holding: bool) -> void:
	var want := holding and main.rig.split and main.overview.share() <= 0.0
	want = want and world.dogs.size() > 1
	if want and not active:
		_start(world, main)
	elif not want and active:
		_stop()
	if not active:
		return
	_slide = minf(1.0, _slide + dt / SLIDE_TIME)
	_rig0.step_world(_slices[0].fill(world, 0), dt)
	second.rig.step_world(_slices[1].fill(world, 1), dt)
	_turn_toward(_screen_dir(world, main.rig), dt)
	_place(main)


## Snaps both halves to where they are heading, for a drive's shot.
func snap(world: SimWorld, main: FollowCamera) -> void:
	if not active:
		return
	_slide = 1.0
	_rig0.snap_world(_slices[0].fill(world, 0))
	second.rig.snap_world(_slices[1].fill(world, 1))
	normal = _screen_dir(world, main.rig)
	_place(main)


func _start(world: SimWorld, main: FollowCamera) -> void:
	active = true
	second.add_to_group(InView.EYES)
	_slide = 0.0
	# a dollhouse is seen from its side in both halves too: from the street
	# camera's height the floors above hide the pair
	var side := main.rig.side_lock.active and main.rig.mode == CameraRig.Mode.SIDE
	for rig: CameraRig in [_rig0, second.rig]:
		rig.side_lock = main.rig.side_lock
		rig.set_mode(CameraRig.Mode.SIDE if side else CameraRig.Mode.STREET)
		rig.yaw = main.rig.yaw
	_rig0.snap_world(_slices[0].fill(world, 0))
	second.rig.snap_world(_slices[1].fill(world, 1))
	normal = _screen_dir(world, main.rig)
	_viewport.size = Vector2i(_root.get_visible_rect().size)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_rect.visible = true


func _stop() -> void:
	active = false
	if second.is_in_group(InView.EYES):
		second.remove_from_group(InView.EYES)
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_rect.visible = false


## Pair 0 to pair 1 as it reads on screen: across by the camera's right,
## up the screen by how far and how high, foreshortened by the pitch.
static func _screen_dir(world: SimWorld, rig: CameraRig) -> Vector2:
	var d := world.dogs[1].position - world.dogs[0].position
	var right := Vector3(cos(rig.yaw), 0.0, -sin(rig.yaw))
	var ahead := Vector3(-sin(rig.yaw), 0.0, -cos(rig.yaw))
	var pitch := deg_to_rad(rig.pitch_deg)
	var s := Vector2(d.dot(right), d.dot(ahead) * sin(pitch) + d.y * cos(pitch))
	return s.normalized() if s.length_squared() > 1e-6 else Vector2.RIGHT


func _turn_toward(want: Vector2, dt: float) -> void:
	var k := 1.0 - pow(0.5, dt / TURN_HALF_LIFE)
	var turned := normal.lerp(want, k)
	normal = turned.normalized() if turned.length_squared() > 1e-6 else want


func _place(main: FollowCamera) -> void:
	var size := _root.get_visible_rect().size
	if Vector2i(size) != _viewport.size:
		_viewport.size = Vector2i(size)
	_material.set_shader_parameter("normal", normal)
	_material.set_shader_parameter("size", size)
	# Each pair to the middle of its half: a quarter of the screen across
	# the cut from the center, moved in the camera's own plane.
	var across := 0.25 * (absf(normal.x) * size.x + absf(normal.y) * size.y) * _ease()
	_pose(main, _rig0, across, size.y)
	_pose(second, second.rig, -across, size.y)


func _ease() -> float:
	return _slide * _slide * (3.0 - 2.0 * _slide)


## Places `cam` from `rig`, moved `px` pixels along the cut's normal (at
## the pivot's depth) so its pair shows that far on the other side.
func _pose(cam: Camera3D, rig: CameraRig, px: float, height: float) -> void:
	cam.fov = rig.fov_deg
	var at := rig.position
	var look := rig.look_point()
	if at.distance_squared_to(look) < 1e-4:
		return
	var basis_now := Basis.looking_at(look - at, Vector3.UP)
	var per_px := 2.0 * at.distance_to(look) * tan(deg_to_rad(rig.fov_deg) * 0.5) / height
	var move := (basis_now.x * normal.x + basis_now.y * normal.y) * px * per_px
	cam.basis = basis_now
	cam.position = at + move
