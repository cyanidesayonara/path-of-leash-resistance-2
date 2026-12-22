class_name SessionKeys
extends RefCounted
## Live play's keys for a Session (moved out of session.gd for its size):
## overlays first, then the toggles each key names in the pause menu and
## the controls legend.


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
	elif k.keycode == KEY_B and sess.view != null:
		var breed := sess.view.cycle_breed()
		print("dog: %s" % DogBreeds.title(breed))
		if sess.progress != null:
			sess.progress.save_breed(breed, sess.save_path)
	elif k.keycode == KEY_BRACKETRIGHT and sess.view != null and sess.world.dogs.size() > 1:
		print("dog 2: %s" % sess.view.cycle_breed(1))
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
