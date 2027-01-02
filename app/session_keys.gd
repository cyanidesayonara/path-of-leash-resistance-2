class_name SessionKeys
extends RefCounted
## Live play's keys for a Session (moved out of session.gd for its size):
## overlays first, then the toggles each key names in the pause menu and
## the controls legend.

## What a pad's buttons press when they are not walking the dog: Start pauses,
## B goes back from any screen. A and the D-pad work a screen's buttons by
## themselves.
const PAD: Dictionary[JoyButton, Key] = {
	JOY_BUTTON_START: KEY_TAB,
	JOY_BUTTON_BACK: KEY_T,
	JOY_BUTTON_DPAD_UP: KEY_V,
	JOY_BUTTON_DPAD_RIGHT: KEY_C,
	JOY_BUTTON_DPAD_DOWN: KEY_L,
	JOY_BUTTON_DPAD_LEFT: KEY_H,
}

## The pads connected, in order; tools/pad_walk.gd puts in two of its own.
static var pads := Callable(Input, "get_connected_joypads")


## The key a pad's button stands for now, or KEY_NONE. In a playtest's try
## Start and Back are the hub's (ui/playtest_hub.gd).
static func from_pad(sess: Session, button: JoyButton) -> Key:
	var photo := sess.photo_mode.active and not sess.menus_freeze()
	if screen_up(sess):
		if button == JOY_BUTTON_B or button == JOY_BUTTON_START:
			return KEY_ESCAPE
		return KEY_SPACE if photo and button == JOY_BUTTON_A else KEY_NONE
	if sess.title_screen != null and sess.title_screen.visible:
		return KEY_NONE
	if button in [JOY_BUTTON_START, JOY_BUTTON_BACK] and not SessionUi.esc_pauses(sess):
		return KEY_NONE
	return PAD.get(button, KEY_NONE)


## Returns true when the button stood for a key, which it pressed.
static func handle_pad(sess: Session, pad: InputEventJoypadButton) -> bool:
	var code := from_pad(sess, pad.button_index) if pad.pressed else KEY_NONE
	if code == KEY_NONE:
		return false
	sess._on_pause_key(code)
	var connected: Array[int] = pads.call()
	if (
		pad.button_index == JOY_BUTTON_START
		and sess.pause_menu != null
		and sess.pause_menu.showing
		and asks_to_join(sess.world.dogs.size(), connected, pad.device)
	):
		sess.pause_menu.offer_coop()
	return true


## Whether Start on this pad is a second player's: one dog walks and another
## pad came first. The pause menu then opens on its two dogs row, so A joins:
## the walk starts again for two, never without asking.
static func asks_to_join(players: int, connected: Array[int], device: int) -> bool:
	return players == 1 and connected.find(device) > 0


## Whether a screen is open over the walk, or over the title.
static func screen_up(sess: Session) -> bool:
	var settings := sess.settings_menu != null and sess.settings_menu.showing
	return settings or sess.menus_freeze() or not SessionUi.open_overlays(sess).is_empty()


## Returns true when an overlay consumed the key (stops PlaytestHub Esc).
static func handle(sess: Session, k: InputEventKey) -> bool:
	if not k.pressed or k.echo:
		return false
	if SessionUi.handle_overlay_key(sess, k.keycode):
		return true
	if sess.controls_legend != null and k.keycode == KEY_H:
		sess.controls_legend.toggle()
	elif k.keycode == KEY_C and sess.camera != null and not sess.photo_mode.active:
		var mode := sess.camera.cycle_mode()
		print("camera: %s" % mode)
		if sess.progress != null:
			sess.progress.save_camera(mode, sess.save_path)
	elif k.keycode == KEY_B and sess.dog_picker != null and not sess.photo_mode.active:
		SessionDogs.open(sess, "")
	elif k.keycode == KEY_R and sess._can_restart():
		sess.restart()
	elif k.keycode == KEY_N:
		var is_muted := not AudioMute.is_muted()
		AudioMute.set_muted(is_muted)
		print("audio: %s" % ("muted" if is_muted else "on"))
		if sess.progress != null:
			sess.progress.save_muted(is_muted, sess.save_path)
	elif k.keycode == KEY_J and sess.weather != null:
		print("weather: %s" % ("rain" if sess.weather.toggle() else "clear"))
	elif k.keycode == KEY_V and sess.camera != null and not sess.photo_mode.active:
		sess.camera.toggle_overview()
		print("view: %s" % ("overview" if sess.camera.overview.on else "play"))
	elif sess.look != null:
		sess.look.handle_key(k.keycode)
	return false
