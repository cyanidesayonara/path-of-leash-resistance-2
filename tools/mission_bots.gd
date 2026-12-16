extends SceneTree
## Plays each mission with its bot (backlog T13, tests/lib/mission_bot.gd)
## and prints what each goal took. Exits 1 when a goal is not met or the
## phone does not break.
##   godot --headless --path . -s tools/mission_bots.gd -- [--mission=<id>]
##     [--seeds=0,1,2] [--break]
## Run through tools/mission_bots.sh, which wraps it in a timeout.

const MISSIONS := "res://data/missions"
## Each barri's Llista is mission-shaped (docs/specs/llista.md): the bot plays
## it whole, every item in one walk.
const LLISTAS := "res://data/llista"
const BREAK_SECONDS := 240.0
## Per mission, a fling that ends in a hard fall (PR 44): the pole to whirl
## off, the way round to lap it and the laps. Found by searching poles,
## ways and laps; a break run with one must end in a fall, not bonks.
const FLINGS := {"plaza_lap": ["bollard_14", 1.0, 1.9]}
## The longest walk, the Volta's five plazas, takes the bot about 1250 s.
const GOAL_SECONDS := 1500.0
## A whole barri's Llista, every plaza and more, may take twice that.
const LLISTA_SECONDS := 3600.0


func _initialize() -> void:
	var only := ""
	var seeds: Array[int] = [0, 1, 2]
	var breaking := false
	var trace := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mission="):
			only = a.trim_prefix("--mission=")
		elif a.begins_with("--seeds="):
			seeds.clear()
			for s in a.trim_prefix("--seeds=").split(","):
				seeds.append(int(s))
		elif a == "--break":
			breaking = true
		elif a == "--trace":
			trace = true
	var failed := 0
	for path in mission_paths():
		if only != "" and path.get_file().get_basename() != only:
			continue
		# a Llista breaks no phone
		if breaking and path.begins_with(LLISTAS):
			continue
		for seed_value in seeds:
			var run := play(path, seed_value, breaking, trace)
			for line: String in run["lines"]:
				print("  " + line)
			print("%s %s seed %d" % ["ok  " if run["ok"] else "FAIL", path.get_file(), seed_value])
			if not run["ok"]:
				failed += 1
	quit(1 if failed > 0 else 0)


static func mission_paths() -> Array[String]:
	var out: Array[String] = []
	for dir: String in [MISSIONS, LLISTAS]:
		var found: Array[String] = []
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".json"):
				found.append(dir.path_join(f))
		found.sort()
		out.append_array(found)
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
	w.start_mission(m)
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
	# a Llista never ends: its run is over when every item is met
	var llista := path.begins_with(LLISTAS)
	var goal_s := LLISTA_SECONDS if llista else GOAL_SECONDS
	var limit := roundi((BREAK_SECONDS if breaking else goal_s) * SimClock.HZ)
	var bot_us := 0
	# hard falls from a fling: a fall from anything else does not count
	var fling_falls := 0
	var sim_us := 0
	for _t in limit:
		if w.mission.state != MissionSim.State.PLAYING:
			break
		if llista and w.mission.goals_done() == m.goals.size():
			break
		var t0 := Time.get_ticks_usec()
		var f := bot.next()
		var t1 := Time.get_ticks_usec()
		w.step([f])
		fling_falls += 1 if w.whirls[0].hard_hit else 0
		bot_us += t1 - t0
		sim_us += Time.get_ticks_usec() - t1
		if trace and w.tick % (SimClock.HZ * 2) == 0:
			print(bot.status())
	var lines := bot.report()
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
		ok = broken
	elif llista:
		ok = w.mission.goals_done() == m.goals.size()
		lines.append("every item met" if ok else "items left")
	else:
		ok = (
			w.mission.state == MissionSim.State.FINISHED
			and w.mission.goals_done() == m.goals.size()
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
