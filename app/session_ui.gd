class_name SessionUi
extends RefCounted
## Wires live-play UI overlays onto Session so Session stays under the file-size
## limit. Never runs during --drive, --shot, or --replay. Also runs the loop
## (docs/specs/loop.md): the metro map's open and stamped stations, the stamp
## on the results card, Continue on the title.

## The intro played before a new save's first walk (backlog 56).
const INTRO := "res://data/cutscenes/walkies.json"
## Played the first time the metro brings the dog to a barri.
const ARRIVAL := "res://data/cutscenes/arrival.json"
## A barri's first sight, by its station (docs/specs/cutscenes.md).
const SIGHT := "res://data/cutscenes/sight_%s.json"
## Played over the results card when a walk stamps a barri; the finale
## instead when that stamp was the last.
const STAMP := "res://data/cutscenes/stamp.json"
const FINALE := "res://data/cutscenes/finale.json"
## The title's hour, from day (0) to golden (1): evening, with the sun still
## high enough to reach the ground of a square.
const TITLE_LIGHT := 0.6

## The network, read once: it is data and does not change while running.
static var _net: Progression


## The overlays that take keys (docs/specs/overlays.md): the walks menu, the
## transit map and photo mode show one at a time, so opening one closes the
## others; the pause menu opens over any of them and takes every key while
## it shows. So Esc always closes the one on top.
static func handle_overlay_key(sess: Session, code: Key) -> bool:
	if SessionMenus.handle_key(sess, code):
		return true
	if sess.dog_picker != null and sess.dog_picker.handle_key(code):
		return true
	if sess.human_picker != null and sess.human_picker.handle_key(code):
		return true
	if sess.pause_menu != null and sess.pause_menu.showing:
		sess.pause_menu.handle_key(code, false, sess._can_restart())
		return true
	if llista_takes(sess, code):
		return true
	var handled := true
	if sess.mission_menu != null and sess.mission_menu.handle_key(code):
		back_to_title(sess)
	elif sess.transit_map != null and sess.transit_map.handle_key(code):
		back_to_title(sess)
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


## The layout file the session plays: every layout lives in data/layouts/.
static func layout_path_of(sess: Session) -> String:
	return "res://data/layouts/%s.json" % sess.layout_id


## L opens the barri's Llista over the walk; while it shows it takes every
## key. Not over the title or another overlay.
static func llista_takes(sess: Session, code: Key) -> bool:
	var run := sess.llista_run
	if run == null or (sess.title_screen != null and sess.title_screen.visible):
		return false
	if run.panel.showing:
		return run.panel.handle_key(code)
	var busy := (
		(sess.mission_menu != null and sess.mission_menu.visible)
		or (sess.transit_map != null and sess.transit_map.visible)
		or sess.photo_mode.active
	)
	return code == KEY_L and not busy and run.panel.handle_key(code)


## Esc with nothing open pauses, except in a playtest's try, where it ends the
## try (PlaytestHub). A walk switched to in standalone play stays standalone.
static func esc_pauses(sess: Session) -> bool:
	return not sess.options.has(PlaytestRunner.IN_PLAYTEST)


## Play on a save with no progress plays the intro, once, and goes straight
## from the door to the first walk: a map with one open station is no choice
## (docs/specs/first-walk.md). Continue opens the map at once.
static func open_map_from_title(sess: Session) -> void:
	var p := sess.progress
	if p != null and not p.has_progress() and not p.intro_seen:
		var film := CutscenePlayer.of(INTRO)
		if film != null:
			p.save_intro_seen(sess.save_path)
			sess.add_child(film)
			film.finished.connect(
				func(_skipped: bool) -> void:
					film.queue_free()
					sess.switch_walk(TitleScreen.FIRST_WALK)
			)
			return
	if p != null and not p.has_progress():
		sess.switch_walk(TitleScreen.FIRST_WALK)
		return
	toggle_overlay(sess, "map")


## Esc on the map or the walks menu opened from the title: back to the
## title, not a camera drifting over no dog.
static func back_to_title(sess: Session) -> void:
	if sess.title_screen == null or not open_overlays(sess).is_empty():
		return
	if sess.title_screen.visible:
		sess.title_screen.focus()
	else:
		sess.title_screen.open()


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
			# a stamp earned outside a mission, in the free walk, lands here
			var got := claim_stamp(sess)
			var opened: Array[String] = got["opened"]
			if str(got["stamp"]) != "":
				refresh_map(sess, opened)
			sess.transit_map.toggle()
			show_stamp_film(sess, str(got["stamp"]))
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
		and not sess.camera.rig.side_lock.active
	):
		sess.camera.set_mode(CameraRig.parse_mode(sess.progress.camera_mode))


static func check_mission_done(sess: Session) -> void:
	if sess.results_card == null or sess.results_card.shown or sess.world.mission == null:
		return
	var m := sess.world.mission
	if m.state == MissionSim.State.PLAYING:
		return
	sess.results_card.show_mission(m)
	var scores := PackedInt32Array()
	for c in sess.world.combos:
		scores.append(c.score)
	sess.results_card.show_score(scores)
	if m.state == MissionSim.State.FINISHED and sess.progress != null:
		if sess.progress.record_walk(sess.mission_path, m.stars()):
			PortalSdk.happytime()
			sess.progress.save_to(sess.save_path)
			if sess.mission_menu != null:
				sess.mission_menu.set_progress(sess.progress.walks)
			if sess.transit_map != null:
				sess.transit_map.set_stars(
					sess.progress.total_stars(), MissionMenu.possible_stars()
				)
		var got := claim_stamp(sess)
		var stamp: String = got["stamp"]
		var opened: Array[String] = got["opened"]
		if stamp != "":
			sess.results_card.show_stamp(stamp_line(stamp, opened))
		refresh_map(sess, opened)
		show_stamp_film(sess, stamp)


## A stamp the save has earned and not yet shown (decision 36: a barri's
## core walks and its Llista core), recorded as shown:
## {stamp: station or "", opened: the stations it opened}. A save from
## before version 5 takes what it has earned as shown, silently.
static func claim_stamp(sess: Session) -> Dictionary:
	var none: Array[String] = []
	var out := {"stamp": "", "opened": none}
	if sess.progress == null:
		return out
	var net := network()
	var now := net.stamped(sess.progress.finished_walks(), sess.progress.llista)
	if not sess.progress.stamps_known:
		for id in now:
			sess.progress.record_stamp(id, "")
		sess.progress.stamps_known = true
		if sess.save_path != "":
			sess.progress.save_to(sess.save_path)
		return out
	var seen: Array[String] = []
	for id in sess.progress.stamps:
		seen.append(id)
	for id in now:
		if seen.has(id):
			continue
		var with_it := seen.duplicate()
		with_it.append(id)
		var before := net.open_from(seen)
		var opened: Array[String] = []
		for at in net.open_from(with_it):
			if not before.has(at):
				opened.append(at)
		sess.progress.record_stamp(id, sess.save_path)
		return {"stamp": id, "opened": opened}
	return out


## The validator film for a stamp just shown, or the finale for the last.
static func show_stamp_film(sess: Session, stamp: String) -> void:
	if stamp == "" or sess.driver != null:
		return
	var net := network()
	var last := net.all_stamped(sess.progress.finished_walks(), sess.progress.llista)
	last = last and not Demo.on()  # the line goes on
	sess.set_meta(SessionHome.FILMED, true)
	play_film(sess, FINALE if last else STAMP, {"barri": net.station_name(stamp)})


## "Stamped: Vila de Gràcia. Now open: Park Güell, Eixample."
static func stamp_line(stamp: String, opened: Array[String]) -> String:
	var line := Words.t("Stamped: %s.") % network().station_name(stamp)
	if not opened.is_empty():
		var names: Array[String] = []
		for id in opened:
			names.append(network().station_name(id))
		line += " " + Words.t("Now open: %s.") % ", ".join(names)
	if network().bosses.has(stamp):
		line += " " + Words.t("Something is awake there. It is not the neighbors.")
	return line


static func network() -> Progression:
	if _net == null:
		_net = Progression.load_network()
		if Demo.on():
			Demo.cut(_net)
		for e in _net.errors:
			printerr("network: ", e)
	return _net


## The player's language, by --lang or their settings. A drive, a replay and
## a session a tool starts speak English whatever the machine does.
static func speak(sess: Session, opts: Dictionary[String, String]) -> void:
	var theirs := sess.settings != null and not sess.own_options
	var lang: String = opts.get("lang", sess.settings.language if theirs else "en")
	Words.use(lang)


## True with --unlock=1: every station open, for testing.
static func unlocked(sess: Session) -> bool:
	var opts := sess.options if sess.own_options else Session.command_line_options()
	return opts.get("unlock", "") == "1"


## Puts the save's open and stamped stations, each barri's walks and the
## station last played from on the map; `fresh` are the stations the walk
## before just opened.
static func refresh_map(sess: Session, fresh: Array[String] = []) -> void:
	if sess.transit_map == null or sess.progress == null:
		return
	var net := network()
	var finished := sess.progress.finished_walks()
	var titles: Dictionary[String, String] = {}
	for w in MissionMenu.WALKS:
		titles[str(w["path"])] = str(w["title"])
	var walks: Dictionary[String, Array] = {}
	var counts: Dictionary[String, Dictionary] = {}
	var lists := LlistaFiles.by_station()
	for at: String in net.barris:
		var list: Array = []
		var done := 0
		for path in net.walks_at(at):
			var stars := sess.progress.stars_for(path)
			done += 1 if finished.has(path) else 0
			var title: String = titles.get(path, path.get_file())
			var day := WalkDay.of(path)
			list.append({"path": path, "title": title, "stars": stars, "day": day})
		walks[at] = list
		var met := 0
		var total := 0
		if lists.has(at):
			total = lists[at]["total"]
			met = sess.progress.llista_met(str(lists[at]["id"])).size()
		counts[at] = {"walked": done, "walks": list.size(), "met": met, "items": total}
		counts[at]["dogs"] = SessionCast.unmet_at(at, sess.progress)
	# the map shows the stamps shown, so one earned lands on the results
	# card or the map, never on its own
	var stamps: Array[String] = []
	for id in sess.progress.stamps:
		stamps.append(id)
	var open_ids := net.open_from(stamps, unlocked(sess))
	sess.transit_map.set_state(open_ids, stamps, walks, sess.progress.last_station, fresh)
	sess.transit_map.set_counts(counts)
	sess.transit_map.set_demo(Demo.on())
	var awake := net.awake(stamps, unlocked(sess))
	var bosses: Dictionary[String, Dictionary] = {}
	for at in awake:
		var path := awake[at]
		bosses[at] = {
			"path": path,
			"title": titles.get(path, path.get_file()),
			"stars": sess.progress.stars_for(path),
		}
	sess.transit_map.set_bosses(bosses)
	if sess.mission_menu != null:
		var locked: Array[String] = []
		for at: String in net.barris:
			if not open_ids.has(at):
				locked.append_array(net.walks_at(at))
		for at: String in net.bosses:
			if not awake.has(at):
				locked.append(net.bosses[at])
		sess.mission_menu.set_locked(locked)


## A walk started live, however it was picked: the map opens on its
## station next time.
static func remember_station(sess: Session) -> void:
	if sess.progress == null or sess.mission_path == "":
		return
	var at := network().station_of(sess.mission_path)
	if at != "" and at != sess.progress.last_station:
		sess.progress.save_station(at, sess.save_path)


## The first metro ride into a barri plays its arrival and then its first
## sight, each once a save. Skipping the arrival skips both.
static func play_arrival(sess: Session) -> void:
	var p := sess.progress
	if p == null or sess.options.get("by_metro", "") != "1" or sess.mission_path == "":
		return
	var at := network().station_of(sess.mission_path)
	# a boss brings a film of its own
	if at == "" or network().is_boss(sess.mission_path):
		return
	var sight := func(skipped: bool) -> void:
		if p.record_film("sight_" + at, sess.save_path) and not skipped:
			play_film(sess, SIGHT % at, {})
	if not p.record_arrival(at, sess.save_path):
		sight.call(false)
		return
	if play_film(sess, ARRIVAL, {"barri": network().station_name(at)}):
		sess.film.finished.connect(sight)


## Plays a film over the walk, which holds still under it, and frees it at
## its end. False when it cannot play here.
static func play_film(sess: Session, path: String, fill: Dictionary[String, String]) -> bool:
	var film := CutscenePlayer.of(path, fill)
	if film == null:
		return false
	film.stage = SessionFilms.stage_of(sess, film.cutscene)
	if film.stage == null and film.cutscene.stage != "":
		film.free()
		return false
	sess.film = film
	sess.add_child(film)
	film.finished.connect(func(_skipped: bool) -> void: film.queue_free())
	return true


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
	sess.transit_map.set_network(network().stations, network().routes)
	if sess.progress != null:
		sess.mission_menu.set_progress(sess.progress.walks)
		sess.transit_map.set_stars(sess.progress.total_stars(), MissionMenu.possible_stars())
		if not sess.progress.stamps_known:
			claim_stamp(sess)
		refresh_map(sess)
	sess.results_card.replay_requested.connect(sess.restart)
	sess.results_card.menu_requested.connect(func() -> void: SessionHome.leave(sess))
	sess.add_child(CameraInput.new(sess))
	sess.add_child(SessionLook.new(sess))
	var ride := MetroRide.new()
	sess.add_child(ride)
	ride.arrived.connect(func(path: String) -> void: sess.switch_walk(path, 0, true))
	sess.transit_map.walk_selected.connect(ride.start_ride)
	remember_station(sess)
	play_arrival(sess)
	sess.pause_menu.set_coop(sess.world != null and sess.world.dogs.size() > 1)
	sess.pause_menu.key_picked.connect(sess._on_pause_key)
	sess.pause_menu.walks_picked.connect(func() -> void: toggle_overlay(sess, "walks"))
	sess.pause_menu.coop_toggled.connect(
		func() -> void:
			var next_players := 1 if (sess.world != null and sess.world.dogs.size() > 1) else 2
			sess.switch_walk(sess.mission_path, next_players)
	)
	SessionMenus.mount(sess)
	SessionDogs.mount(sess)
	SessionHumans.mount(sess)
	sess.pause_menu.dogs_picked.connect(func() -> void: SessionDogs.open(sess, "pause"))
	sess.pause_menu.human_picked.connect(func() -> void: SessionHumans.open(sess, "pause"))
	if sess.driver == null:
		sess.llista_run = SessionLlista.start(sess, layout_path_of(sess))
	sess.pause_menu.settings_picked.connect(
		func() -> void: SessionMenus.open_settings(sess, "pause")
	)
	sess.touch_controls = TouchControls.new()
	sess.touch_controls.forced = WebPerf.force_mobile
	sess.touch_controls.pause_requested.connect(
		func() -> void:
			if sess.pause_menu != null and not sess.pause_menu.showing:
				sess.pause_menu.open(sess._can_restart())
	)
	sess.add_child(sess.touch_controls)
	if show_title:
		sess.look.hold_light(TITLE_LIGHT)
		sess.title_screen = TitleScreen.new()
		sess.add_child(sess.title_screen)
		if sess.progress != null:
			sess.title_screen.set_stars(sess.progress.total_stars(), MissionMenu.possible_stars())
			sess.title_screen.set_continue(sess.progress.has_progress())
		sess.title_screen.start_walk.connect(sess.switch_walk)
		sess.title_screen.open_map.connect(func() -> void: open_map_from_title(sess))
		sess.title_screen.open_walks.connect(func() -> void: toggle_overlay(sess, "walks"))
		sess.title_screen.quit_requested.connect(func() -> void: sess.get_tree().quit())
		sess.title_screen.open_settings.connect(
			func() -> void: SessionMenus.open_settings(sess, "title")
		)
		sess.title_screen.open_dogs.connect(func() -> void: SessionDogs.open(sess, "title"))
		sess.title_screen.open_human.connect(func() -> void: SessionHumans.open(sess, "title"))
		sess.title_screen.visibility_changed.connect(func() -> void: sync_hud(sess))
		sess.title_screen.open()


## Whether somebody is choosing their dog or their human.
static func picking(sess: Session) -> bool:
	if sess.dog_picker != null and sess.dog_picker.showing:
		return true
	return sess.human_picker != null and sess.human_picker.showing


## The HUD, the place name and the controls legend stay off the title; the legend also
## follows its setting and steps aside while touch controls are up.
static func sync_hud(sess: Session) -> void:
	var on_title := sess.title_screen != null and sess.title_screen.visible
	var on_touch := sess.touch_controls != null and sess.touch_controls.showing
	if sess.controls_legend != null:
		var hints := sess.settings == null or sess.settings.show_hints
		sess.controls_legend.visible = hints and not on_title and not on_touch
	if sess.hud != null:
		sess.hud.visible = not on_title
	if sess.place_banner != null:
		sess.place_banner.visible = not on_title
	if sess.place_labels != null:
		sess.place_labels.visible = not on_title


## Applies --touch=1 and default web/phone render scale before GameSettings.apply.
static func prepare_mobile(sess: Session, opts: Dictionary[String, String]) -> void:
	if opts.get("touch", "") == "1":
		WebPerf.force_mobile = true
		UiFit.force_phone = true
	if sess.settings != null and not sess.settings.has_render_scale:
		var sz := sess.get_viewport().get_visible_rect().size
		sess.settings.render_scale = WebPerf.default_render_scale(
			sz, WebPerf.is_web(), WebPerf.is_phone(), GameSettings.SCALES
		)


## Keeps touch controls out of menus, title, results, and overlays, clearing held fingers.
static func sync_touch(sess: Session) -> void:
	var tc := sess.touch_controls
	if tc == null:
		return
	var on_title := sess.title_screen != null and sess.title_screen.visible
	var on_results := sess.results_card != null and sess.results_card.shown
	var blocked := (
		on_title or on_results or sess.menus_freeze() or not open_overlays(sess).is_empty()
	)
	var show_now := tc.showing and not blocked
	if tc.visible != show_now:
		tc.visible = show_now
		TouchControls.active = show_now
		if not show_now:
			tc.clear_held()
		sync_hud(sess)
