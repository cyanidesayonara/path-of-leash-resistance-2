class_name DriveState
extends RefCounted
## What a drive's `state` and `expect` steps read from a session (Drive):
## kept apart from the step runner so each stays under the size cap.


## What a `state` step records: tick, hash, bodies, ropes and each system's
## counters. An `expect` step checks the same dict.
static func of(s: Session, name: String, cutscene_last: Dictionary) -> Dictionary:
	var bodies: Array = []
	for d in s.world.dogs:
		bodies.append({"dog": [d.position.x, d.position.y, d.position.z]})
	for h in s.world.humans:
		bodies.append({"human": [h.position.x, h.position.y, h.position.z]})
	var ropes: Array = []
	for ri in s.world.ropes.size():
		var r := s.world.ropes[ri]
		var above := _above_floor(s.world, r)
		var entry := {
			"rest": snappedf(r.rest, 0.001),
			"stretch": snappedf(r.stretch, 0.001),
			"contacts": r.contacts,
			"winding": snappedf(r.winding, 0.01),
			"static_winding": snappedf(r.static_winding, 0.01),
			"lowest": snappedf(above.x, 0.001),
			"highest": snappedf(above.y, 0.001),
		}
		if ri < s.world.tugs.size():
			var t := s.world.tugs[ri]
			entry["tension"] = snappedf(t.tension, 0.01)
			entry["conv"] = t.state
			entry["patience"] = snappedf(t.patience, 0.01)
		if ri < s.world.whirls.size():
			var w := s.world.whirls[ri]
			entry["whirl"] = w.state
			entry["whirl_turns"] = snappedf(w.turns_done, 0.01)
		ropes.append(entry)
	var state := {
		"name": name,
		"tick": s.world.tick,
		"hash": s.world.state_hash(),
		"bodies": bodies,
		"loose": _loose_spots(s),
		"ropes": ropes,
		"leash": s.world.leash,
	}
	var cast := SessionCast.of(s)
	if cast != null:
		state["cast"] = {"waiting": cast.waiting.size(), "met": cast.met_count()}
	var f := s.world.flock
	if f != null:
		state["flock"] = {"state": f.state, "spot": f.spot, "bursts": f.bursts}
	var hz := s.world.hazards
	if hz != null:
		state["hazards"] = {
			"count": hz.kinds.size(),
			"hits": hz.hits,
			"near_misses": hz.near_misses,
		}
	var cr := s.world.crowd
	if cr != null:
		state["crowd"] = {"walkers": cr.size(), "npc_ropes": cr.ropes.size()}
	var b := s.world.business
	if b != null:
		state["business"] = {
			"sniffs": b.sniffs, "marks": b.marks, "digs": b.digs, "bladder": Array(b.bladder)
		}
	if not cutscene_last.is_empty():
		state["cutscene"] = cutscene_last
	if s.pause_menu != null:
		state["ui"] = DriveUi.reading(s)
	var m := s.world.mission
	if m != null:
		state["mission"] = {
			"state": m.state, "done": Array(m.done), "cracks": Array(m.cracks), "stars": m.stars()
		}
	var co := s.world.coop
	if co != null:
		state["coop"] = {
			"maypoles": co.maypoles,
			"sync_whirls": co.sync_whirls,
			"team_saves": co.team_saves,
			"cross_holds": co.cross_holds,
			"catches": co.catches,
			"bails": co.bails
		}
	if s.world.buried != null:
		state["buried"] = {"item": s.world.buried.item, "found_by": s.world.buried.found_by}
	if s.world.scenes != null:
		var scenes := {}
		for what in s.world.scenes.all:
			var one := s.world.scenes.all[what]
			scenes[what] = {"phase": one.phase, "wins": one.wins, "ate": Array(one.ate)}
		state["scenes"] = scenes
	var combos: Array = []
	for c in s.world.combos:
		var names: Array = []
		for k in c.tricks:
			names.append(ComboSim.NAMES[k])
		combos.append(
			{
				"score": c.score,
				"points": c.points,
				"multiplier": c.multiplier,
				"tricks": names,
				"banks": c.banks,
				"losses": c.losses,
				"last_lost": c.last_lost
			}
		)
	if not combos.is_empty():
		state["combos"] = combos
	if not s.world.autopilots.is_empty():
		var aps: Array = []
		for ap in s.world.autopilots:
			(
				aps
				. append(
					{
						"state": ap.state,
						"pending": ap.pending,
						"bump_warn": ap.bump_warn,
						"bumps": ap.bumps,
						"falls": ap.falls,
						"phone_broken": ap.phone_broken,
					}
				)
			)
		state["autopilots"] = aps
	return state


## Each loose prop's spot, by id, to the millimeter: engine physics, not
## the sim, so not in the hash.
static func _loose_spots(s: Session) -> Dictionary:
	var out := {}
	for n in s.greybox.get_children():
		if n is RigidBody3D and n.has_meta(GreyboxBuilder.LOOSE_META):
			var p := (n as RigidBody3D).global_position
			out[str(n.get_meta(GreyboxBuilder.LOOSE_META))] = [
				snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)
			]
	return out


## The rope's lowest and highest interior point above the floor under it.
static func _above_floor(world: SimWorld, rope: RopeSim) -> Vector2:
	var lo := INF
	var hi := -INF
	for i in range(1, RopeSim.N - 1):
		var p := rope.points[i]
		var above := p.y - Collide.floor_y(world.solids, Vector3(p.x, 100.0, p.z), 0.0)
		lo = minf(lo, above)
		hi = maxf(hi, above)
	return Vector2(lo, hi)
