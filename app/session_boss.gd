class_name SessionBoss
extends RefCounted
## Puts a mission's boss on stage: its body and the banner that says what to
## do about it (docs/specs/bosses.md).


static func open(sess: Session) -> void:
	var boss := sess.world.boss
	var body: Node3D = null
	if boss is GullSim:
		var gull := GullView.new()
		sess.add_child(gull)
		gull.bind(sess.world)
		body = gull
	elif boss is GegantBossSim:
		var giant := GegantBossView.new()
		sess.add_child(giant)
		giant.bind(sess.world)
		body = giant
	elif boss is GatSim:
		var cat := GatView.new()
		sess.add_child(cat)
		cat.bind(sess.world, sess.greybox, sess.dog_vfx)
		body = cat
	elif boss is DracSim:
		var drac := DracView.new()
		sess.add_child(drac)
		drac.bind(sess.world, sess.greybox, sess.dog_vfx)
		body = drac
	elif boss is SweeperSim:
		var sweeper := SweeperView.new()
		sess.add_child(sweeper)
		sweeper.bind(sess.world)
		body = sweeper
	if boss != null:
		sess.add_child(BossBanner.of(sess.world))
		SessionFilms.open(sess, body)


## The light the walk is always taken in, whatever the player's own is.
static func light(sess: Session) -> void:
	var m := sess.world.mission
	# --light only: the choice saved with K is for walks that have none
	var asked := sess.options if sess.own_options else Session.command_line_options()
	if m != null and m.mission.light != "" and not asked.has("light"):
		sess.look.set_light(LightPreset.parse(m.mission.light))


## Starts the mission, a boss at the part this try begins with, and has the
## recording remember which.
static func start(sess: Session, m: Mission) -> void:
	var opts := sess.options if sess.own_options else Session.command_line_options()
	var asked: String = opts.get("part", "1")
	var part := clampi(asked.to_int(), 1, 3)
	if sess.playback != null:
		part = sess.playback.part
	else:
		sess.recording.part = part
	sess.world.start_mission(m, part)


## The options of the next try: a lost fight goes on from the part it was
## lost in, a won one from the beginning.
static func retry(from: Session, fresh: Session) -> void:
	fresh.options = from.options
	fresh.own_options = from.own_options
	var m := from.world.mission
	if m == null or from.world.boss == null:
		return
	var opts := from.options if from.own_options else Session.command_line_options()
	fresh.options = opts.duplicate()
	fresh.own_options = true
	fresh.options[SessionFilms.WOKE] = from.mission_path
	if m.boss_part == 0 or m.state == MissionSim.State.PLAYING:
		return
	fresh.options["part"] = str(m.boss_part) if m.state == MissionSim.State.FAILED else "1"
