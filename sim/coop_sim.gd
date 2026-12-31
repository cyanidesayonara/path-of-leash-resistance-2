class_name CoopSim
extends RefCounted
## Two-leash couch co-op mechanics (docs/BACKLOG.md, item 92):
## active only when players > 1 (null in solo so solo goldens are untouched).
## Tracks four collaborative two-leash tricks:
##  - MAYPOLE: both leashes simultaneously wrap/touch the same pole for 0.25 s
##  - SYNC_WHIRL: both pairs whirl or fling simultaneously
##  - TEAM_SAVE: one pair foils/KOs a pickpocket stalking the other pair's human
##  - CROSS_HOLD: both player leashes cross and hold contact via RopeCross

const MAYPOLE_HOLD := 0.25  # s both leashes must hold the same pole
const MAYPOLE_COOLDOWN := 6.0  # s before the same pole scores Maypole again
const SYNC_COOLDOWN := 4.0  # s between Sync-Whirl triggers
const CROSS_HOLD_TIME := 0.20  # s two player leashes held crossed
const CROSS_COOLDOWN := 4.0  # s between cross-hold counts

var maypoles := 0
var sync_whirls := 0
var team_saves := 0
var cross_holds := 0

var _maypole_pole := -1
var _maypole_t := 0.0
var _maypole_cd := 0.0
var _sync_cd := 0.0
var _cross_t := 0.0
var _cross_cd := 0.0
var _saves_was := PackedInt32Array()
var _hero_was := PackedInt32Array()


func _init(pairs: int) -> void:
	_saves_was.resize(pairs)
	_hero_was.resize(pairs)


func step(world: SimWorld, dt: float) -> void:
	if world.ropes.size() < 2:
		return
	_maypole_cd = maxf(0.0, _maypole_cd - dt)
	_sync_cd = maxf(0.0, _sync_cd - dt)
	_cross_cd = maxf(0.0, _cross_cd - dt)
	_step_maypole(world, dt)
	_step_sync_whirl(world)
	_step_team_save(world)
	_step_cross_hold(world, dt)


func tally(what: String) -> int:
	match what:
		"maypole":
			return maypoles
		"sync_whirl":
			return sync_whirls
		"team_save":
			return team_saves
		"cross":
			return cross_holds
	return maypoles + sync_whirls + team_saves + cross_holds


func has_activity() -> bool:
	return maypoles > 0 or sync_whirls > 0 or team_saves > 0 or cross_holds > 0


func write_state(out: StreamPeerBuffer) -> void:
	out.put_32(maypoles)
	out.put_32(sync_whirls)
	out.put_32(team_saves)
	out.put_32(cross_holds)
	out.put_32(_maypole_pole)
	out.put_double(_maypole_t)
	out.put_double(_maypole_cd)
	out.put_double(_sync_cd)
	out.put_double(_cross_t)
	out.put_double(_cross_cd)
	for n in _saves_was:
		out.put_32(n)
	for n in _hero_was:
		out.put_32(n)


func _step_maypole(world: SimWorld, dt: float) -> void:
	var shared := _shared_pole(world.ropes[0], world.ropes[1], world.rope_obstacles)
	if shared >= 0 and _maypole_cd <= 0.0:
		if shared == _maypole_pole:
			_maypole_t += dt
		else:
			_maypole_pole = shared
			_maypole_t = dt
		if _maypole_t >= MAYPOLE_HOLD:
			maypoles += 1
			_maypole_t = 0.0
			_maypole_cd = MAYPOLE_COOLDOWN
	else:
		_maypole_pole = -1
		_maypole_t = 0.0


func _step_sync_whirl(world: SimWorld) -> void:
	if _sync_cd > 0.0 or world.whirls.size() < 2:
		return
	if world.whirls[0].is_active() and world.whirls[1].is_active():
		sync_whirls += 1
		_sync_cd = SYNC_COOLDOWN


func _step_team_save(world: SimWorld) -> void:
	if world.pests == null:
		return
	var rescuer := -1
	var saved := -1
	var n := mini(world.autopilots.size(), world.pests.saves.size())
	for i in n:
		if world.pests.saves[i] > _saves_was[i]:
			rescuer = i
		_saves_was[i] = world.pests.saves[i]
		var hs := world.autopilots[i].mood.hero_saves
		if hs > _hero_was[i]:
			saved = i
		_hero_was[i] = hs
	if rescuer >= 0 and saved >= 0 and rescuer != saved:
		team_saves += 1


func _step_cross_hold(world: SimWorld, dt: float) -> void:
	if world.cross == null or _cross_cd > 0.0:
		_cross_t = 0.0
		return
	if world.cross.held.size() >= 2 and world.cross.held[0] > 0 and world.cross.held[1] > 0:
		_cross_t += dt
		if _cross_t >= CROSS_HOLD_TIME:
			cross_holds += 1
			_cross_t = 0.0
			_cross_cd = CROSS_COOLDOWN
	else:
		_cross_t = 0.0


static func _shared_pole(a: RopeSim, b: RopeSim, obs: RopeObstacles) -> int:
	for idx in a.touch:
		if idx >= 0 and idx < obs.size() and obs.is_pole(idx) and b.touch.has(idx):
			return idx
	return -1
