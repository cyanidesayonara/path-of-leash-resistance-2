class_name SessionUi
extends RefCounted
## Wires live-play UI overlays onto Session so Session stays under the file-size
## limit. Never runs during --drive, --shot, or --replay.


## The overlays that take keys (docs/specs/overlays.md): the walks menu, the
## transit map and photo mode show one at a time, so opening one closes the
## others; the pause menu opens over any of them and takes every key while
## it shows. So Esc always closes the one on top.
static func handle_overlay_key(sess: Session, code: Key) -> bool:
	if sess.pause_menu != null and sess.pause_menu.showing:
		sess.pause_menu.handle_key(code, false, sess._can_restart())
		return true
	var handled := true
	if sess.mission_menu != null and sess.mission_menu.handle_key(code):
		pass
	elif sess.transit_map != null and sess.transit_map.handle_key(code):
		pass
	elif code == KEY_T and sess.transit_map != null:
		toggle_overlay(sess, "map")
	elif code == KEY_P and sess.driver == null and sess.playback == null and sess.camera != null:
		toggle_overlay(sess, "photo")
	elif sess.photo_mode.active and code in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER]:
		if code == KEY_ESCAPE:
			sess._toggle_photo_mode()
		else:
			PhotoMode.snap_photo(sess.get_viewport())
	elif sess.flythrough.active and sess.title_screen == null and code in [KEY_ESCAPE, KEY_SPACE]:
		sess.flythrough.stop()
	elif (
		sess.pause_menu != null
		and sess.pause_menu.handle_key(code, esc_pauses(sess), sess._can_restart())
	):
		pass
	else:
		handled = false
	return handled


## Esc with nothing open pauses, except in a playtest's try, where it ends the
## try (PlaytestHub). A walk switched to in standalone play stays standalone.
static func esc_pauses(sess: Session) -> bool:
	return not sess.options.has(PlaytestRunner.IN_PLAYTEST)


## Opens the walks menu ("walks"), the transit map ("map") or photo mode
## ("photo") alone, closing the other two, or closes it when it is open.
static func toggle_overlay(sess: Session, which: String) -> void:
	var was_open := which in open_overlays(sess)
	if sess.mission_menu != null and sess.mission_menu.visible:
		sess.mission_menu.toggle()
	if sess.transit_map != null and sess.transit_map.visible:
		sess.transit_map.toggle()
	if sess.photo_mode.active:
		sess._toggle_photo_mode()
	if was_open:
		return
	match which:
		"walks":
			sess.mission_menu.toggle()
		"map":
			sess.transit_map.toggle()
		"photo":
			sess._toggle_photo_mode()


## Which of the walks menu, the transit map and photo mode are open.
static func open_overlays(sess: Session) -> Array[String]:
	var out: Array[String] = []
	if sess.mission_menu != null and sess.mission_menu.visible:
		out.append("walks")
	if sess.transit_map != null and sess.transit_map.visible:
		out.append("map")
	if sess.photo_mode.active:
		out.append("photo")
	return out


static func apply_saved_camera(sess: Session, opts: Dictionary[String, String]) -> void:
	if sess.progress == null:
		return
	if (
		not opts.has("camera")
		and sess.progress.camera_mode != ""
		and sess.world.dogs.size() == 1
		and sess.camera != null
	):
		sess.camera.set_mode(CameraRig.parse_mode(sess.progress.camera_mode))


static func check_mission_done(sess: Session) -> void:
	if sess.results_card == null or sess.results_card.shown or sess.world.mission == null:
		return
	var m := sess.world.mission
	if m.state == MissionSim.State.PLAYING:
		return
	sess.results_card.show_mission(m)
	if m.state == MissionSim.State.FINISHED and sess.progress != null:
		if sess.progress.record_walk(sess.mission_path, m.stars()):
			sess.progress.save_to()
			if sess.mission_menu != null:
				sess.mission_menu.set_progress(sess.progress.walks)
			if sess.transit_map != null:
				sess.transit_map.set_stars(sess.progress.total_stars())


static func mount(sess: Session, show_title: bool) -> void:
	sess.mission_menu = MissionMenu.new()
	sess.controls_legend = ControlsLegend.new()
	sess.results_card = ResultsCard.new()
	sess.transit_map = TransitMap.new()
	sess.pause_menu = PauseMenu.new()
	var uis: Array[Node] = [
		sess.mission_menu,
		sess.controls_legend,
		sess.results_card,
		sess.transit_map,
		sess.pause_menu,
	]
	for ui_node: Node in uis:
		sess.add_child(ui_node)
	sess.mission_menu.selected.connect(sess.switch_walk)
	if sess.progress != null:
		sess.mission_menu.set_progress(sess.progress.walks)
		sess.transit_map.set_stars(sess.progress.total_stars(), MissionMenu.possible_stars())
	sess.results_card.replay_requested.connect(sess.restart)
	sess.results_card.menu_requested.connect(func() -> void: toggle_overlay(sess, "map"))
	var ride := MetroRide.new()
	sess.add_child(ride)
	ride.arrived.connect(sess.switch_walk)
	sess.transit_map.walk_selected.connect(ride.start_ride)
	sess.pause_menu.key_picked.connect(sess._on_pause_key)
	sess.pause_menu.walks_picked.connect(func() -> void: toggle_overlay(sess, "walks"))
	if show_title:
		sess.title_screen = TitleScreen.new()
		sess.add_child(sess.title_screen)
		if sess.progress != null:
			sess.title_screen.set_stars(sess.progress.total_stars(), MissionMenu.possible_stars())
		sess.title_screen.start_walk.connect(sess.switch_walk)
		sess.title_screen.open_walks.connect(func() -> void: toggle_overlay(sess, "walks"))
		sess.title_screen.quit_requested.connect(func() -> void: sess.get_tree().quit())
		sess.title_screen.open()
