class_name SessionMenus
extends RefCounted
## The settings and the two screens behind them, the controls and the
## credits, wired onto a Session (docs/specs/settings.md, controls.md), and
## the pause when nobody is looking.

const STICK_MOVED := 0.5  # of its travel: a stick at rest drifts


## The settings menu: each change is applied and saved at once; closing it
## goes back to the screen that opened it.
static func mount(sess: Session) -> void:
	if sess.settings == null:
		sess.settings = GameSettings.new()
	sess.settings_menu = SettingsMenu.new()
	sess.controls_menu = ControlsMenu.new()
	sess.credits_screen = CreditsScreen.new()
	var screens: Array[Node] = [sess.settings_menu, sess.controls_menu, sess.credits_screen]
	for each in screens:
		sess.add_child(each)
	sess.settings_menu.set_values(sess.settings.to_dict())
	SessionUi.sync_hud(sess)
	sess.settings_menu.changed.connect(
		func(key: String, value: Variant) -> void:
			if not sess.settings.set_value(key, value):
				return
			sess.settings.apply(sess.get_viewport(), not sess.own_options)
			if key == "language":
				Words.use(sess.settings.language)
				name_controls(sess)
			_save(sess)
			SessionUi.sync_hud(sess)
	)
	sess.settings_menu.closed.connect(
		func() -> void:
			var back: String = sess.settings_menu.get_meta("back", "")
			if back == "title" and sess.title_screen != null:
				sess.title_screen.open()
			elif back == "pause":
				sess.pause_menu.open(sess._can_restart())
	)
	sess.settings_menu.controls_picked.connect(
		func() -> void:
			sess.settings_menu.stand_aside(true)
			_show_binds(sess)
			sess.controls_menu.open()
	)
	sess.settings_menu.credits_picked.connect(
		func() -> void:
			sess.settings_menu.stand_aside(true)
			sess.credits_screen.open()
	)
	var back_again := func() -> void: sess.settings_menu.stand_aside(false)
	sess.controls_menu.closed.connect(back_again)
	sess.credits_screen.closed.connect(back_again)
	_mount_binds(sess)
	name_controls(sess)


## Opens the settings from the title or the pause menu, which close under it.
static func open_settings(sess: Session, from: String) -> void:
	sess.settings_menu.set_meta("back", from)
	sess.settings_menu.set_values(sess.settings.to_dict())
	sess.settings_menu.open()


## The settings, or a screen opened from them, on top: it takes the key.
static func handle_key(sess: Session, code: Key) -> bool:
	if sess.settings_menu == null:
		return false
	return (
		sess.controls_menu.handle_key(code)
		or sess.credits_screen.handle_key(code)
		or sess.settings_menu.handle_key(code)
	)


## The window went behind another, or a pad came loose: a walk with nothing
## open over it pauses. Never a drive or a replay; a playtest has its own hub.
static func nobody_looks(sess: Session) -> void:
	if sess.progress == null or sess.pause_menu == null or sess.world == null:
		return
	if sess.driver != null or not SessionUi.esc_pauses(sess) or _on_the_way(sess):
		return
	if sess.settings == null or not sess.settings.pause_unfocused:
		return
	var over := sess.world.mission != null and sess.world.mission.state != MissionSim.State.PLAYING
	var on_title := sess.title_screen != null and sess.title_screen.visible
	if over or on_title or sess.menus_freeze() or not SessionUi.open_overlays(sess).is_empty():
		return
	sess.pause_menu.open(sess._can_restart())


## A film or a metro ride has the screen.
static func _on_the_way(sess: Session) -> bool:
	for child in sess.get_children():
		var ride := child as MetroRide
		if child is CutscenePlayer or (ride != null and ride.riding):
			return true
	return false


## A pad came or went: its player is remapped, and the walk waits for one lost.
static func pads_changed(sess: Session, connected: bool) -> void:
	if sess.world == null:
		return
	sess._map_input()
	KeyNames.on_pad = KeyNames.on_pad and connected
	name_controls(sess)
	if not connected:
		nobody_looks(sess)


## What the screens call each control: the player's own key, or their pad's
## button when a pad is what they last touched.
static func name_controls(sess: Session) -> void:
	var binds := InputSetup.binds
	var pads := Input.get_connected_joypads()
	var maker := Input.get_joy_name(pads[0]) if not pads.is_empty() else ""
	var names: Dictionary[String, String] = {}
	for action: String in InputSetup.PAD_BUTTONS:
		names[action] = (
			KeyBinds.pad_label(binds.pad(action), maker)
			if KeyNames.on_pad
			else InputSetup.key_label(0, 1, action)
		)
	names["move"] = "Stick" if KeyNames.on_pad else _walk_keys()
	KeyNames.names = names
	if sess.controls_legend != null:
		sess.controls_legend.refresh()
	if sess.hud != null:
		sess.hud.refresh()
	if sess.business_prompt != null and sess.world != null:
		var n := sess.world.dogs.size()
		sess.business_prompt.bind(sess.world, InputSetup.business_labels(n, pads, KeyNames.on_pad))


## Whether the last press was a pad's or a key's; the screens follow it. Two
## players share the names, so they are the pad's only when both hold one.
static func touched(sess: Session, event: InputEvent) -> void:
	var stick := event as InputEventJoypadMotion
	var pad := event is InputEventJoypadButton
	if stick != null:
		pad = absf(stick.axis_value) > STICK_MOVED
		if not pad:
			return
	elif not pad and not event is InputEventKey:
		return
	if pad and sess.world != null and sess.world.dogs.size() > 1:
		pad = Input.get_connected_joypads().size() > 1
	if pad != KeyNames.on_pad:
		KeyNames.on_pad = pad
		name_controls(sess)


static func _walk_keys() -> String:
	var out := ""
	for action: String in ["move_up", "move_left", "move_down", "move_right"]:
		var one := InputSetup.key_label(0, 1, action)
		out += one if one.length() == 1 else " %s " % Words.t(one)
	return out.strip_edges()


static func _mount_binds(sess: Session) -> void:
	sess.controls_menu.key_chosen.connect(
		func(action: String, physical: Key, code: Key) -> void:
			_chosen(sess, sess.settings.binds.bind_key(action, physical, code))
	)
	sess.controls_menu.pad_chosen.connect(
		func(action: String, button: JoyButton) -> void:
			_chosen(sess, sess.settings.binds.bind_pad(action, button))
	)
	sess.controls_menu.reset_picked.connect(
		func() -> void:
			sess.settings.binds.reset()
			_chosen(sess, true)
	)


static func _chosen(sess: Session, taken: bool) -> void:
	if not taken:
		sess.controls_menu.refuse()
		return
	sess._map_input()
	_show_binds(sess)
	name_controls(sess)
	_save(sess)


static func _show_binds(sess: Session) -> void:
	var names: Dictionary[String, String] = {}
	var pads := Input.get_connected_joypads()
	var maker := Input.get_joy_name(pads[0]) if not pads.is_empty() else ""
	for action: String in InputSetup.KEYS_P1:
		names["key/" + action] = Words.t(InputSetup.key_label(0, 1, action))
	for action: String in InputSetup.PAD_BUTTONS:
		names["pad/" + action] = KeyBinds.pad_label(sess.settings.binds.pad(action), maker)
	sess.controls_menu.set_names(names)


static func _save(sess: Session) -> void:
	if sess.save_path != "":
		sess.settings.save_to(sess.settings_path)
