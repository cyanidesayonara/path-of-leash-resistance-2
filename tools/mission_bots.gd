extends SceneTree
## Plays each mission with its bot (backlog T13, tests/lib/mission_bot.gd)
## and prints what each goal took. Exits 1 when a goal is not met or the
## phone does not break.
##   godot --headless --path . -s tools/mission_bots.gd -- [--mission=<id>]
##     [--seeds=0,1,2] [--break] [--llista] [--dog=bulldog]
## --llista plays each barri's Llista instead (docs/specs/llista.md): its
## items as one mission, less the combo, which a bot banks by chance.
## Run through tools/mission_bots.sh, which wraps it in a timeout.

const MISSIONS := "res://data/missions"
const BREAK_SECONDS := 240.0
## Per mission, a fling that ends in a hard fall (PR 44): the pole to whirl
## off, the way round to lap it and the laps. Found by searching poles,
## ways and laps; a break run with one must end in a fall, not bonks.
const FLINGS := {"plaza_lap": ["bollard_14", 1.0, 1.9]}
## The longest walk, the Volta's five plazas, takes the bot about 1250 s.
const GOAL_SECONDS := 1500.0

## The dog that walks (DogKind).
static var dog := DogKind.PLAIN


func _initialize() -> void:
	var only := ""
	var seeds: Array[int] = [0, 1, 2]
	var breaking := false
	var trace := false
	var lists := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mission="):
			only = a.trim_prefix("--mission=")
		elif a.begins_with("--seeds="):
			seeds.clear()
			for s in a.trim_prefix("--seeds=").split(","):
				seeds.append(int(s))
		elif a.begins_with("--dog="):
			dog = a.trim_prefix("--dog=")
		elif a == "--break":
			breaking = true
		elif a == "--trace":
			trace = true
		elif a == "--llista":
			lists = true
	var failed := 0
	for path in LlistaFiles.paths() if lists else mission_paths():
		if only != "" and path.get_file().get_basename() != only:
			continue
		for seed_value in seeds:
			var run := (
				play_llista(path, seed_value) if lists else play(path, seed_value, breaking, trace)
			)
			for line: String in run["lines"]:
				print("  " + line)
			print("%s %s seed %d" % ["ok  " if run["ok"] else "FAIL", path.get_file(), seed_value])
			if not run["ok"]:
				failed += 1
	quit(1 if failed > 0 else 0)


static func mission_paths() -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(MISSIONS):
		if f.ends_with(".json"):
			out.append(MISSIONS.path_join(f))
	out.sort()
	return out


## One run: {"ok", "lines", "ticks", "tries"}.
static func play(path: String, seed_value: int, breaking: bool, trace := false) -> Dictionary:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(path, r)
	if not r.errors.is_empty():
		return {"ok": false, "lines": r.errors, "ticks": 0, "tries": 0}
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(seed_value, 1, lay)
	w.set_dog(0, dog)
	w.start_mission(m)
	# the barri's Llista, watched alongside: which items this walk meets
	var lr := DataReader.new()
	var list := LlistaFiles.for_layout(m.layout_path, lay, lr)
	var watch: LlistaWatch = LlistaWatch.new(list, w) if list != null else null
	var bot: MissionBot = (
		MissionBreakBot.new(w, lay, seed_value) if breaking else MissionBot.new(w, lay, seed_value)
	)
	var fling: Array = FLINGS.get(m.id, [])
	if breaking and not fling.is_empty():
		var pole_id: String = fling[0]
		var spin: float = fling[1]
		var laps: float = fling[2]
		var pole := lay.solid(pole_id)
		bot.fling_pole = obstacle_of(w, pole) if pole != null else -1
		if bot.fling_pole < 0:
			return {
				"ok": false, "lines": ["no pole %s to fling off" % pole_id], "ticks": 0, "tries": 0
			}
		bot.fling_spin = spin
		bot.fling_laps = laps
	var limit := roundi((BREAK_SECONDS if breaking else GOAL_SECONDS) * SimClock.HZ)
	var bot_us := 0
	# hard falls from a fling: a fall from anything else does not count
	var fling_falls := 0
	var sim_us := 0
	for _t in limit:
		if w.mission.state != MissionSim.State.PLAYING:
			break
		var t0 := Time.get_ticks_usec()
		var f := bot.next()
		var t1 := Time.get_ticks_usec()
		w.step([f])
		if watch != null:
			watch.step(w)
		fling_falls += 1 if w.whirls[0].hard_hit else 0
		bot_us += t1 - t0
		sim_us += Time.get_ticks_usec() - t1
		if trace and w.tick % (SimClock.HZ * 2) == 0:
			print(bot.status())
	var lines := bot.report()
	if watch != null and not breaking:
		lines.append(llista_line(watch))
	lines.append("time: bot %.1f s, sim %.1f s" % [bot_us / 1e6, sim_us / 1e6])
	var ok: bool
	if breaking:
		var broken := w.mission.state == MissionSim.State.FAILED
		var wanted := " (wanted one off %s)" % fling[0] if not fling.is_empty() else ""
		lines.append(
			(
				"phone %s, %d whirls, fling falls %d%s"
				% ["broken" if broken else "whole", bot.break_tries, fling_falls, wanted]
			)
		)
		if not fling.is_empty():
			broken = broken and fling_falls > 0
		ok = broken != m.lessons  # a walk of lessons never breaks one
	else:
		ok = (
			w.mission.state == MissionSim.State.FINISHED
			and w.mission.goals_done() == m.goals.size()
		)
	var total := 0
	for n in bot.tries:
		total += n
	return {"ok": ok, "lines": lines, "ticks": w.tick, "tries": total}


## "llista: 7 of 15 met, core 4 of 6 (missing five_diamant, two_whirls)".
static func llista_line(watch: LlistaWatch) -> String:
	var l := watch.llista
	var core := 0
	var core_met := 0
	var missing: Array[String] = []
	for i in l.size():
		if l.is_core(i):
			core += 1
			if watch.is_met(i):
				core_met += 1
			else:
				missing.append(l.item_id(i))
	var line := (
		"llista: %d of %d met, core %d of %d" % [watch.met_count(), l.size(), core_met, core]
	)
	if not missing.is_empty():
		line += " (missing %s)" % ", ".join(missing)
	return line


## One run of a Llista's items, less its combo: {"ok", "lines", "ticks", "tries"}.
static func play_llista(path: String, seed_value: int) -> Dictionary:
	var r := DataReader.new()
	var got := LlistaFiles.load_llista(path, r)
	if not r.errors.is_empty():
		return {"ok": false, "lines": r.errors, "ticks": 0, "tries": 0}
	var l: Llista = got[0]
	var lay: Layout = got[1]
	var m := l.mission
	var kept: Array[MissionGoal] = []
	for g in m.goals:
		if g.kind != MissionGoal.Kind.COMBO:
			kept.append(g)
	m.goals = kept
	# a list is watched, never cracked: its walk ends only at home
	m.cracks = 999
	var w := SimWorld.new(seed_value, 1, lay)
	w.set_dog(0, dog)
	w.start_mission(m)
	var bot := MissionBot.new(w, lay, seed_value)
	var limit := roundi(GOAL_SECONDS * SimClock.HZ)
	for _t in limit:
		if w.mission.state != MissionSim.State.PLAYING:
			break
		w.step([bot.next()])
	var lines := bot.report()
	var ok := w.mission.goals_done() == m.goals.size()
	lines.append(
		(
			"%d of %d items, %s"
			% [w.mission.goals_done(), m.goals.size(), MissionSim.State.keys()[w.mission.state]]
		)
	)
	var total := 0
	for n in bot.tries:
		total += n
	return {"ok": ok, "lines": lines, "ticks": w.tick, "tries": total}


## The rope obstacle that stands for solid s, or -1.
static func obstacle_of(w: SimWorld, s: Solid) -> int:
	var obs := w.rope_obstacles
	for o in obs.size():
		if obs.center[o] == Vector2(s.center.x, s.center.z):
			return o
	return -1
