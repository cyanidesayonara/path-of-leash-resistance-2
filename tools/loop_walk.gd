extends SceneTree
## Plays the whole loop through the real session and its overlays (backlog
## 52, docs/specs/loop.md): a new save clicks Play on the title, Gracia and
## the first walk on the metro map, and rides in; the mission bot (backlog
## T13) plays the walk through the session's step_sim; the results card must
## name the stamp, the map must open the stations the stamp opened, and a new
## session over the same save must offer Continue and open the map on Gracia
## with the stamp. Run through tools/loop_walk.sh, which keeps user:// out
## of the real save. Prints one line per failed expectation and exits 1 when
## any failed.

const FIRST_WALK := "res://data/missions/first_walk.json"
const PARK_WALK := "res://data/missions/park_guell_walk.json"
## Sim ticks the bot plays per frame: the walk is played, not watched.
const TICKS_PER_FRAME := 240
## Sim seconds before the bot gives up on the walk (mission_bots.gd's limit).
const WALK_SECONDS := 1500.0
## Frames any one stage may take before the run gives up.
const STAGE_FRAMES := 600
const BOOT_FRAMES := 3
## Seconds of the intro watched before a key skips it.
const INTRO_WATCH := 1.0
const OPENED := ["park_guell", "eixample", "sagrada"]

var session: Session
var failures: Array[String] = []
var bot: MissionBot
var _stage := "boot"
var _stage_frames := 0
var _wait := BOOT_FRAMES
var _save := ""
var _escaped := false
var _intro_done := false


func _initialize() -> void:
	var opts := Session.command_line_options()
	_save = opts.get("save", "user://loop_walk_save.json")
	if FileAccess.file_exists(_save):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_save))
	InputSetup.install()
	_boot()
	print("loop: a new save at %s" % _save)


func _boot() -> void:
	var s := Session.new()
	s.options = {"title": "1", "save": _save}
	s.own_options = true
	root.add_child(s)
	_follow(s)
	_wait = BOOT_FRAMES


func _follow(s: Session) -> void:
	session = s
	if not s.restarted.is_connected(_on_restarted):
		s.restarted.connect(_on_restarted)


func _on_restarted(fresh: Node) -> void:
	var s: Session = fresh
	_follow(s)
	_wait = BOOT_FRAMES


func _process(_delta: float) -> bool:
	_wait -= 1
	if _wait > 0:
		return false
	_stage_frames += 1
	if _stage_frames > STAGE_FRAMES and _stage != "walk":
		_fail("stuck at %s" % _stage)
		return _finish()
	match _stage:
		"boot":
			_on_title(false, "intro")
		"intro":
			_on_intro()
		"map":
			_on_map()
		"ride":
			_on_ride()
		"walk":
			_on_walk()
		"results":
			_on_results()
		"resume":
			_on_title(true, "resumed")
		"resumed":
			_on_resumed()
		"far":
			_on_far()
		"far_resume":
			_on_title(true, "far_check")
		"far_check":
			_on_far_check()
		"done":
			return _finish()
	return false


func _go(stage: String) -> void:
	_stage = stage
	_stage_frames = 0


func _live() -> bool:
	return (
		session != null
		and is_instance_valid(session)
		and session.is_inside_tree()
		and session.world != null
	)


func _on_title(resuming: bool, next: String) -> void:
	if not _live() or session.title_screen == null or not session.title_screen.visible:
		return
	var title := session.title_screen
	_expect(
		title.play_label() == ("Continue" if resuming else "Play"),
		"the title offers %s (got %s)" % ["Continue" if resuming else "Play", title.play_label()]
	)
	_press(title.buttons()[0], "title")
	_go(next)


## Play on a new save plays the intro (backlog 56) before the map, and a
## key press, then its release, skips it; Play again goes straight to the
## map.
func _on_intro() -> void:
	var film := _film()
	if _intro_done:
		if film != null:
			_fail("Play played the intro a second time")
			_go("done")
		elif session.transit_map.visible:
			_go("map")
		return
	if film == null:
		if session.transit_map.visible:
			_fail("Play on a new save opened the map without the intro")
			_go("done")
		return
	if film.t < INTRO_WATCH:
		return
	_expect(not session.transit_map.visible, "the map waits for the intro")
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_SPACE
		ev.physical_keycode = KEY_SPACE
		ev.pressed = down
		Input.parse_input_event(ev)
	_intro_done = true
	_go("map")


## The intro, if it is playing over the session.
func _film() -> CutscenePlayer:
	for c in session.get_children():
		if c is CutscenePlayer:
			return c
	return null


## Continue never plays the intro: no film, from the first frame on.
func _no_film_on_continue() -> bool:
	if _film() == null:
		return true
	_fail("Continue played the intro")
	_go("done")
	return false


func _on_map() -> void:
	var tm := session.transit_map
	if tm == null or not tm.visible:
		return
	var only: Array[String] = ["gracia"]
	_expect(tm.open_ids == only, "a new save opens Gracia only")
	_expect(tm.selected == "gracia", "the map opens on Gracia")
	var llista: Array = tm.llista_at.get("gracia", [])
	_expect(llista.size() >= 10, "the map lists Gracia's Llista (backlog 54)")
	for n in tm.find_children("*", "", true, false):
		if n is PanelContainer:
			var panel: PanelContainer = n
			var size := panel.get_combined_minimum_size()
			_expect(size.x <= 1240.0 and size.y <= 690.0, "the map with its Llista fits 1280x720")
			break
	if not _escaped:
		# Esc on the map opened from the title goes back to the title
		_escaped = true
		SessionUi.handle_overlay_key(session, KEY_ESCAPE)
		_expect(session.title_screen.visible, "Esc on the map goes back to the title")
		_go("boot")
		return
	var walk := _button(tm, "The First Walk")
	if walk == null:
		_fail("the map lists no First Walk at Gracia")
		_go("done")
		return
	_press(walk, "map")
	_go("ride")


func _on_ride() -> void:
	if not _live() or session.mission_path != FIRST_WALK:
		return
	# the walk's own session: the bot plays it, the session's clock stands still
	session.set_process(false)
	bot = MissionBot.new(session.world, session.layout, 1)
	_go("walk")


func _on_walk() -> void:
	var w := session.world
	for _i in TICKS_PER_FRAME:
		if w.mission.state != MissionSim.State.PLAYING:
			break
		session.step_sim([bot.next()] as Array[InputFrame])
	SessionUi.check_mission_done(session)
	if w.mission.state == MissionSim.State.PLAYING:
		if w.tick > roundi(WALK_SECONDS * SimClock.HZ):
			_fail("the bot did not finish the first walk: %s" % ", ".join(bot.report()))
			_go("done")
		return
	_expect(w.mission.state == MissionSim.State.FINISHED, "the first walk finished")
	session.set_process(true)
	_go("results")


func _on_results() -> void:
	var card := session.results_card
	if card == null or not card.shown:
		return
	_expect(card.stamp_text.begins_with("Stamped: Vila de Gr"), "results name the stamp")
	_expect(card.stamp_text.contains("Now open:"), "results name the opened stations")
	var tm := session.transit_map
	for id: String in OPENED:
		_expect(tm.open_ids.has(id), "the map opens %s" % id)
	_expect(tm.stamped_ids.has("gracia"), "the map stamps Gracia")
	var progress := SaveProgress.load_save(_save)
	_expect(progress.stars_for(FIRST_WALK) > 0, "the save holds the first walk")
	_expect(progress.last_station == "gracia", "the save remembers Gracia")
	# quit: the session goes, the save stays; launch again on the title
	session.queue_free()
	session = null
	_boot()
	_go("resume")


func _on_resumed() -> void:
	if not _no_film_on_continue():
		return
	var tm := session.transit_map
	if tm == null or not tm.visible:
		return
	_expect(tm.selected == "gracia", "Continue opens the map on Gracia")
	_expect(tm.stamped_ids.has("gracia"), "the stamp is still there")
	for id: String in OPENED:
		_expect(tm.open_ids.has(id), "%s is still open" % id)
	var locked := _button(tm, "Montju")
	_expect(locked != null and locked.disabled, "Montjuic stays locked")
	# ride to a newly opened barri: the map must open there next launch
	var park := _button(tm, "Park G")
	if park == null:
		_fail("the map has no Park Guell station")
		_go("done")
		return
	_press(park, "map")
	var walk := _button(tm, "Terrasses")
	if walk == null:
		_fail("Park Guell lists no walk")
		_go("done")
		return
	_press(walk, "map")
	_go("far")


func _on_far() -> void:
	if not _live() or session.mission_path != PARK_WALK:
		return
	session.queue_free()
	session = null
	_boot()
	_go("far_resume")


func _on_far_check() -> void:
	if not _no_film_on_continue():
		return
	var tm := session.transit_map
	if tm == null or not tm.visible:
		return
	_expect(tm.selected == "park_guell", "Continue opens the map on Park Guell, last played")
	_go("done")


func _button(tm: TransitMap, text: String) -> Button:
	for b in tm.buttons():
		if b.text.contains(text):
			return b
	return null


func _press(b: Button, where: String) -> void:
	print("loop: %s: click '%s'" % [where, b.text])
	b.pressed.emit()


func _expect(ok: bool, what: String) -> void:
	if ok:
		print("loop: ok: %s" % what)
	else:
		_fail(what)


func _fail(what: String) -> void:
	failures.append(what)
	printerr("loop: FAIL: %s" % what)


func _finish() -> bool:
	if session != null and is_instance_valid(session):
		session.queue_free()
	print("loop: %s" % ("all ok" if failures.is_empty() else "%d failed" % failures.size()))
	quit(0 if failures.is_empty() else 1)
	return true
