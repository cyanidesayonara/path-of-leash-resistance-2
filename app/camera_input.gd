class_name CameraInput
extends Node
## Reads the player's hand on the camera (CameraHand, docs/specs/camera.md,
## Input) in live play: the mouse wheel, - and = (or the keypad's) zoom, a
## right drag (the cursor held while it lasts) or the first pad's right
## stick turns and tilts, Z and X turn. Keys are read by position, as
## InputSetup binds them, so no layout puts them on a player's key; - and =
## repeat while held. Quiet while a menu, the map, photo mode, the title,
## the overview, a flythrough or the split screen is up; drives and
## replays never mount it.

const KEY_TURN_LEFT := KEY_Z
const KEY_TURN_RIGHT := KEY_X
const KEYS_ZOOM_IN: Array[Key] = [KEY_EQUAL, KEY_KP_ADD]
const KEYS_ZOOM_OUT: Array[Key] = [KEY_MINUS, KEY_KP_SUBTRACT]

var _sess: Session
var _dragging := false


func _init(sess: Session) -> void:
	_sess = sess


func _unhandled_input(event: InputEvent) -> void:
	if not live(_sess):
		_drag(false)
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		var notch := mb.factor if mb.factor > 0.0 else 1.0
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_drag(mb.pressed)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_sess.camera.zoom_by(-notch)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_sess.camera.zoom_by(notch)
		else:
			return
	elif event is InputEventMouseMotion and _dragging:
		var mm: InputEventMouseMotion = event
		_sess.camera.drag(mm.relative)
	elif event is InputEventKey:
		var k: InputEventKey = event
		if not k.pressed:
			return
		if k.physical_keycode in KEYS_ZOOM_IN:
			_sess.camera.zoom_by(-1.0)
		elif k.physical_keycode in KEYS_ZOOM_OUT:
			_sess.camera.zoom_by(1.0)
		else:
			return
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not live(_sess):
		_drag(false)
		return
	var rate := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_TURN_LEFT):
		rate.x -= 1.0
	if Input.is_physical_key_pressed(KEY_TURN_RIGHT):
		rate.x += 1.0
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		rate.x += CameraHand.shaped(Input.get_joy_axis(pads[0], JOY_AXIS_RIGHT_X))
		rate.y += CameraHand.shaped(Input.get_joy_axis(pads[0], JOY_AXIS_RIGHT_Y))
	if rate != Vector2.ZERO:
		_sess.camera.hold(rate, delta)


func _drag(on: bool) -> void:
	if on == _dragging:
		return
	_dragging = on
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


## Whether the camera is the player's to move just now.
static func live(s: Session) -> bool:
	return (
		s.camera != null
		and s.follow_camera
		and s.driver == null
		and not s.menus_freeze()
		and (s.pause_menu == null or not s.pause_menu.showing)
		and (s.title_screen == null or not s.title_screen.visible)
		and SessionUi.open_overlays(s).is_empty()
		and not s.camera.overview.on
		and not s.flythrough.active
		and (s.split == null or not s.split.active)
	)
