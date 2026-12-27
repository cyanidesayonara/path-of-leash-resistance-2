class_name SessionLook
extends Node
## The look button in live play (docs/specs/look-at.md): reads it, turns the
## camera (SightLook) and keeps the prompt. Off wherever the player's hand is off
## the camera: a menu, the map, photo mode, the overview, the split screen.

var prompt := LookPrompt.new()
var _clear := false
var _sess: Session


func _init(sess: Session) -> void:
	_sess = sess


func _ready() -> void:
	add_child(prompt)


func _process(delta: float) -> void:
	if _sess.camera == null or _sess.world == null:
		return
	var sight := _sess.camera.sight
	if not CameraInput.live(_sess) or not _sess.camera.can_look():
		sight.on = false
		if _clear:
			_clear = false
			clear_view(_sess, false)
		prompt.show_sight({}, "", delta)
		return
	for p in _sess.world.dogs.size():
		var action := InputSetup.action_name(p, InputSetup.LOOK)
		if Input.is_action_just_pressed(action):
			sight.press()
		elif Input.is_action_just_released(action):
			sight.release()
	var key: String = KeyNames.names.get(InputSetup.LOOK, "")
	prompt.show_sight({} if sight.on else sight.what, key, delta)
	if _clear != sight.on:
		_clear = sight.on
		clear_view(_sess, _clear)


## The walk's goals step aside while there is something to look at.
static func clear_view(sess: Session, on: bool) -> void:
	if sess.hud != null:
		sess.hud.visible = not on
