class_name SessionUi
extends RefCounted
## Wires live-play UI overlays onto Session so Session stays under the file-size
## limit. Never runs during --drive, --shot, or --replay.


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
	sess.results_card.replay_requested.connect(sess.restart)
	sess.results_card.menu_requested.connect(func() -> void: sess.mission_menu.toggle())
	sess.transit_map.walk_selected.connect(sess.switch_walk)
	sess.pause_menu.key_picked.connect(sess._on_pause_key)
	if show_title:
		sess.title_screen = TitleScreen.new()
		sess.add_child(sess.title_screen)
		sess.title_screen.start_walk.connect(sess.switch_walk)
		sess.title_screen.open_walks.connect(func() -> void: sess.mission_menu.toggle())
		sess.title_screen.quit_requested.connect(func() -> void: sess.get_tree().quit())
		sess.title_screen.open()
