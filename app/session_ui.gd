class_name SessionUi
extends RefCounted
## Wires live-play UI overlays onto Session so Session stays under the file-size
## limit. Never runs during --drive, --shot, or --replay.


static func handle_overlay_key(sess: Session, code: Key) -> bool:
	var handled := true
	if sess.mission_menu != null and sess.mission_menu.handle_key(code):
		pass
	elif sess.transit_map != null and (code == KEY_T or sess.transit_map.handle_key(code)):
		if code == KEY_T:
			sess.transit_map.toggle()
	elif code == KEY_P and sess.driver == null and sess.playback == null and sess.camera != null:
		sess._toggle_photo_mode()
	elif sess.photo_mode.active and code in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER]:
		if code == KEY_ESCAPE:
			sess._toggle_photo_mode()
		else:
			PhotoMode.snap_photo(sess.get_viewport())
	elif sess.flythrough.active and sess.title_screen == null and code in [KEY_ESCAPE, KEY_SPACE]:
		sess.flythrough.stop()
	elif (
		sess.pause_menu != null
		and sess.pause_menu.handle_key(code, not sess.own_options, sess._can_restart())
	):
		pass
	else:
		handled = false
	return handled


static func apply_saved_audio_and_camera(sess: Session, opts: Dictionary[String, String]) -> void:
	if sess.progress == null:
		return
	if sess.progress.muted and sess.barri_audio != null:
		sess.barri_audio.toggle_mute()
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
	sess.results_card.menu_requested.connect(func() -> void: sess.mission_menu.toggle())
	var ride := MetroRide.new()
	sess.add_child(ride)
	ride.arrived.connect(sess.switch_walk)
	sess.transit_map.walk_selected.connect(ride.start_ride)
	sess.pause_menu.key_picked.connect(sess._on_pause_key)
	if show_title:
		sess.title_screen = TitleScreen.new()
		sess.add_child(sess.title_screen)
		if sess.progress != null:
			sess.title_screen.set_stars(sess.progress.total_stars(), MissionMenu.possible_stars())
		sess.title_screen.start_walk.connect(sess.switch_walk)
		sess.title_screen.open_walks.connect(func() -> void: sess.mission_menu.toggle())
		sess.title_screen.quit_requested.connect(func() -> void: sess.get_tree().quit())
		sess.title_screen.open()
