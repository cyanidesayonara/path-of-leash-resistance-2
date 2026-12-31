class_name BotTraffic
extends RefCounted
## A mission bot's road sense (backlog T13): out of a vehicle's way, and
## where to wait beside a lane for a near miss (docs/specs/hazards.md).

## Traffic: a vehicle whose lane passes this near a body, within LOOK_AHEAD,
## is one to step out of the way of.
const DODGE_CLEAR := 0.6  # m beyond the hit radii
const LOOK_AHEAD := 2.5  # s
## Near misses: wait this far beyond a vehicle's hit radius (margin 1.2).
const NEAR_WAIT := 0.7  # m
## Goals her human has to walk into by themselves: a try lasts longer.
const LONG_TRIES: Array[MissionGoal.Kind] = [
	MissionGoal.Kind.DOMINO,
	MissionGoal.Kind.SPRAY,
	MissionGoal.Kind.WAVE,
	MissionGoal.Kind.CASTELL,
	MissionGoal.Kind.OLLIE,
	MissionGoal.Kind.CHAIRS,
	MissionGoal.Kind.SPARKS,
	MissionGoal.Kind.CREMADA,
	MissionGoal.Kind.SWIM,
	MissionGoal.Kind.LETTERS
]
## Goals she goes to where they are just now (haunt).
const HAUNTS: Array[MissionGoal.Kind] = [
	MissionGoal.Kind.KITE,
	MissionGoal.Kind.BOAR,
	MissionGoal.Kind.OLLIE,
	MissionGoal.Kind.CHAIRS,
	MissionGoal.Kind.SPARKS,
	MissionGoal.Kind.LETTERS
]
const FAR_BIRDS := 160  # steps of path, a flock right across the barri: the same
const HELD_AT := 2.6  # m behind her human, where she digs in
const POST_SEEN := 4.0  # m ahead of her human
const POST_CLEAR := HumanSim.RADIUS + 0.15  # m from its side
const TOW_SEEN := 1.2
const TOW_CLEAR := HumanSim.RADIUS + 0.35  # the same, towed
## The muralist's cloud: the seconds a human needs to be past it.
const CROSS_TIME := 3.9
## The skater's line: this far from it her human waits, and she stands to have
## the leash cross it low (docs/specs/raval.md).
const LINE_CLEAR := 2.8  # m
const LINE_ON := 1.2  # m
const LINE_STAND := 0.75  # m
const CHAIRS_BACK := 1.6  # m past the tower, where she leans back
const OFF_AT := 5.4  # m, from a table: its slam reaches further


## Out of the way of a vehicle about to pass too near her or her human:
## she pulls away from its lane, her human after her. Null when none is.
## While she waits for a near miss she lets one pass as close as it will.
static func dodge(world: SimWorld, waiting: bool) -> InputFrame:
	var hz := world.hazards
	if hz == null:
		return null
	var bodies: Array[Vector3] = [world.dogs[0].position, world.humans[0].position]
	var radii: Array[float] = [DogSim.RADIUS, HumanSim.RADIUS]
	for i in hz.kinds.size():
		var v := flat(hz.vel[i])
		var spd := v.length()
		if not hz.active(i) or spd < 0.1:
			continue
		var dir := v / spd
		var r := HazardSim.radius_of(hz.kinds[i])
		for b in 2:
			var rel := flat(bodies[b] - hz.pos[i])
			var along := rel.dot(dir)
			if along < -r or (along - r) / spd > LOOK_AHEAD:
				continue
			var side := rel - dir * along
			var clear := r + radii[b] + (0.15 if waiting and b == 0 else DODGE_CLEAR)
			if side.length() >= clear:
				continue
			var away := side.normalized() if side.length() > 1e-3 else Vector2(-dir.y, dir.x)
			return InputFrame.make(away, InputFrame.Act.SPRINT)
	return null


## The firecrackers are lit and her human would walk under them: she runs
## back the way they came and digs in until the smoke clears
## (docs/specs/badalona.md). Null when there is nothing to hold back from.
static func hold_back(world: SimWorld, careful := true) -> InputFrame:
	var first := _hold_from_the_rest(world)
	if first != null or not careful:
		return first
	return _off_the_post(world)


static func _hold_from_the_rest(world: SimWorld) -> InputFrame:
	if world.boars != null and world.boars.minds():
		return _off_her_line(world)
	var sparks := _off_the_sparks(world)
	if sparks != null:
		return sparks
	var string := world.traca
	if world.skater != null:
		var off := _off_the_line(world)
		if off != null:
			return off
	if string == null or not string.lit():
		return _off_the_table(world)
	var human := world.humans[0].position
	var gap := string.gap(human)
	if gap > TracaSim.NOTICE + 0.6 or gap < 0.2:
		return null
	var mid := (string.from + string.to) * 0.5
	var across := flat(string.to - string.from).orthogonal().normalized()
	var away := across * signf(flat(human - mid).dot(across))
	return _hold(world, away, HELD_AT)


## The phone is cracked and a post stands in her human's way: she pulls them
## past it, to the side she is on. The warning over their head comes too late
## for a slack leash, so she looks further. A first crack she risks, as
## players do.
static func _off_the_post(world: SimWorld) -> InputFrame:
	var h := world.humans[0]
	if world.mission.cracks[0] < 1 or h.arrived or h.paused or h.next >= h.route.size():
		return null
	var way := flat(h.route[h.next] - h.position).normalized()
	if world.autopilots[0].state in [HumanAutopilot.State.TURN, HumanAutopilot.State.DASH]:
		way = flat(h.facing).normalized()  # off their route, eyes on the phone
	var off := _past_a_post(world, way, POST_CLEAR, POST_SEEN)
	if off == null and world.ropes[0].stretch > 1.0:
		var pull := flat(world.dogs[0].position - h.position).normalized()
		off = _past_a_post(world, pull, TOW_CLEAR, TOW_SEEN)
		if off != null:
			off = InputFrame.make(off.move, 0)
	return off


## Pulls to one side of the first post her human meets going `way`, or null.
static func _past_a_post(world: SimWorld, way: Vector2, clear: float, seen: float) -> InputFrame:
	var h := world.humans[0]
	var across := way.orthogonal()
	var at := flat(h.position)
	var obs := world.rope_obstacles
	var lat := INF
	var near := seen
	for o in obs.near(at.min(at + way * near), at.max(at + way * near), clear + 0.3):
		var rel := obs.center[o] - at
		var along := rel.dot(way)
		if not obs.is_pole(o) or obs.top[o] < h.position.y + HumanAutopilot.BUMP_MIN_TOP:
			continue
		if along <= 0.0 or along > near or absf(rel.dot(across)) > obs.radius[o] + clear:
			continue
		near = along
		lat = rel.dot(across)
	if lat == INF:
		return null
	var hers := flat(world.dogs[0].position - h.position).dot(across)
	var side := signf(hers) if absf(hers) > 0.8 or absf(lat) < 0.05 else -signf(lat)
	return InputFrame.make(across * (side if side != 0.0 else 1.0), InputFrame.Act.SPRINT)


## The sow has seen them (docs/specs/collserola.md): her human is towed out
## of her line, to the side they are nearest.
static func _off_her_line(world: SimWorld) -> InputFrame:
	var line := flat(world.boars.facing).orthogonal()
	var off := flat(world.humans[0].position - world.boars.pos).dot(line)
	if absf(off) < 0.1:
		off = flat(world.dogs[0].position - world.boars.pos).dot(line)
	return InputFrame.make(line * (1.0 if off >= 0.0 else -1.0), InputFrame.Act.SPRINT)


## The same at a domino table with the winning tile up
## (docs/specs/santa-coloma.md).
static func _off_the_table(world: SimWorld) -> InputFrame:
	if world.domino == null:
		return _out_of_the_cloud(world)
	var human := world.humans[0].position
	for i in world.domino.tables.size():
		var gap := world.domino.gap(i, human)
		if world.domino.raised(i) > 0.0 and gap < DominoSim.NOTICE + 0.8 and gap > 0.2:
			return _hold(world, flat(human - world.domino.tables[i]).normalized(), OFF_AT)
	return null


## The muralist will spray before her human is past her cloud
## (docs/specs/sant-adria.md): held off until it has blown away.
static func _out_of_the_cloud(world: SimWorld) -> InputFrame:
	var sim := world.spray
	if sim == null:
		return _off_the_wave(world)
	var human := world.humans[0].position
	var gap := sim.gap(human)
	if gap > SpraySim.RADIUS + 1.8 or sim.until_spray() > CROSS_TIME:
		return null
	var off := flat(human - sim.zone)
	if off.dot(flat(world.humans[0].facing)) > 0.0 and gap > SpraySim.RADIUS + 0.4:
		return null  # already through
	return _hold(world, off.normalized(), OFF_AT)


## Her human is about to walk under the wave (docs/specs/sitges.md) with too
## little of the calm left to get across: held off until it has run back. One
## who dawdles under it is pulled out, on or to the dry side.
static func _off_the_wave(world: SimWorld) -> InputFrame:
	var sim := world.wave
	if sim == null:
		return _off_the_pinya(world)
	var h := world.humans[0]
	var gap := sim.gap(h.position)
	var ahead := signf(h.facing.x) if absf(h.facing.x) > 0.3 else 0.0
	if gap < 0.2:
		var past := sim.ground.end.x if ahead > 0.0 else sim.ground.position.x
		var to_go := absf(past - h.position.x)
		var needs := to_go / HumanSim.WALK_SPEED + 0.8
		if sim.phase() == WaveSim.Phase.DRAIN or sim.until_wash() > needs:
			return null
		var up := h.position.z - sim.ground.position.y
		var out := Vector2(0.0, -1.0) if up < to_go else Vector2(ahead, 0.0)
		return InputFrame.make(out, InputFrame.Act.SPRINT)
	var across := sim.ground.size.x / HumanSim.WALK_SPEED
	if gap > 1.6 or sim.until_wash() > across + 0.8:
		return null
	var off := flat(h.position) - sim.ground.get_center()
	if off.x * ahead > 0.0:
		return null  # already through
	return _hold(world, Vector2(signf(off.x), 0.0), OFF_AT)


## Her human is about to walk over the colla's ground (docs/specs/tarragona.md)
## and would still be on it when they run in: held off till the tower is down.
## One who dawdles there is pulled out the nearest way.
static func _off_the_pinya(world: SimWorld) -> InputFrame:
	var sim := world.pinya
	if sim == null:
		return _off_the_pilones(world)
	var h := world.humans[0]
	var gap := sim.gap(h.position)
	var off := flat(h.position - sim.middle)
	var way := flat(h.facing)
	if gap <= 0.0:
		if sim.standing() or sim.phase() == PinyaSim.Phase.OPEN:
			return null
		var along := off.dot(way)  # m still to walk to the far edge
		var side := off.length_squared() - along * along
		var to_go := sqrt(maxf(PinyaSim.REACH * PinyaSim.REACH - side, 0.0)) - along
		if sim.until_close() > to_go / HumanSim.WALK_SPEED + 0.8:
			return null
		return _hold(world, off.normalized(), OFF_AT)
	if gap > 1.6 or off.dot(way) > 0.0:
		return null
	var across := 2.0 * PinyaSim.REACH / HumanSim.WALK_SPEED
	if sim.until_close() > across + 0.8:
		return null
	return _hold(world, off.normalized(), OFF_AT)


## The bollards are up, or will be before her human is over them
## (docs/specs/pilones.md): held off until they sink.
static func _off_the_pilones(world: SimWorld) -> InputFrame:
	var sim := world.pilones
	if sim == null:
		return _off_the_kite(world)
	var h := world.humans[0]
	for foot in sim.feet:
		var off := flat(h.position - foot)
		if off.length() > 1.9 or off.dot(flat(h.facing)) > 0.0:
			continue
		if sim.until_clear() <= 0.0 and sim.until_rise() > off.length() / HumanSim.WALK_SPEED + 0.8:
			return null
		return _hold(world, off.normalized(), HELD_AT + 1.0)
	return null


## The kite comes down on her human's way (docs/specs/kite.md): held off
## until it climbs, or hurried out from under it.
static func _off_the_kite(world: SimWorld) -> InputFrame:
	var sim := world.kite
	if sim == null or sim.phase == KiteSim.Phase.PINNED:
		return null
	var h := world.humans[0]
	var gap := sim.gap(h.position)
	var off := flat(h.position - (sim.land + sim.haul) * 0.5)
	var ahead := flat(h.facing)
	var across := 2.0 * (KiteSim.REACH + HumanSim.RADIUS) / HumanSim.WALK_SPEED
	if gap > 1.6 or sim.until_down() > across + 1.4:
		return null
	if off.dot(ahead) > 0.0:
		return null  # already through
	return _hold(world, off.normalized(), OFF_AT)


## The skater would meet her human on the line: held off till they have gone
## by, or towed over if they are on it already.
static func _off_the_line(world: SimWorld) -> InputFrame:
	var sim := world.skater
	var h := world.humans[0]
	var gap := sim.gap(h.position)
	if gap > LINE_CLEAR or sim.phase == SkaterSim.Phase.DOWN:
		return null
	var off := _side_of(sim, h.position)
	if flat(h.facing).dot(off) > 0.0 and gap > SkaterSim.BODY + 0.3:
		return null  # across already
	var ahead := (h.position - sim.position()).dot(sim.facing())
	var until := maxf(ahead, 0.0) / SkaterSim.SPEED
	if sim.phase == SkaterSim.Phase.WAIT:
		until += SkaterSim.WAIT_TIME - sim.timer
	var over := (gap + SkaterSim.BODY) / HumanSim.WALK_SPEED
	if ahead < -SkaterSim.BODY or until > over + 0.8:
		return null  # gone by, or time enough
	if gap < LINE_ON:
		var to := _side_of(sim, world.dogs[0].position)
		return InputFrame.make(to, InputFrame.Act.SPRINT)
	return _hold(world, off, OFF_AT)


## A devil's sparks fall, or are about to, where her human walks next.
static func _off_the_sparks(world: SimWorld) -> InputFrame:
	var sim := world.cremada
	if sim == null:
		return null
	var h := world.humans[0]
	for i in sim.at.size():
		var off := flat(h.position - sim.at[i])
		if sim.state[i] != CremadaSim.Devil.SHOWER and sim.state[i] != CremadaSim.Devil.RAISE:
			continue
		if off.length() < CremadaSim.REACH + 1.2 and sim.state[i] != CremadaSim.Devil.SIT:
			return _hold(world, off.normalized(), HELD_AT)
	return null


## From the skater's line to `p`, square to it, 1 m long.
static func _side_of(sim: SkaterSim, p: Vector3) -> Vector2:
	var across := flat(sim.to - sim.from).orthogonal().normalized()
	return across if flat(p - sim.from).dot(across) >= 0.0 else -across


## Over the line from her human, close to it: the leash crosses it by her
## collar, where a skater can clear it.
static func _bar(world: SimWorld) -> Vector3:
	var sim := world.skater
	var h := world.humans[0].position
	var way := (sim.to - sim.from).normalized()
	var along := clampf((h - sim.from).dot(way), 3.0, sim.from.distance_to(sim.to) - 3.0)
	var off := _side_of(sim, h) * -LINE_STAND
	return sim.from + way * along + Vector3(off.x, 0.0, off.y)


## Across the tower from the way it leans, or from her human while it stands.
static func _behind_the_chairs(world: SimWorld) -> Vector3:
	var sim := world.chairs
	var way := (world.humans[0].position - sim.at) * Vector3(1.0, 0.0, 1.0)
	if sim.warns():
		way = sim.way
	return sim.at - way.normalized() * CHAIRS_BACK


## Standing still where a goal wants the leash held, she digs in.
static func dig_in(g: MissionGoal, f: InputFrame) -> InputFrame:
	if g.kind in [MissionGoal.Kind.OLLIE, MissionGoal.Kind.CHAIRS] and f.move == Vector2.ZERO:
		return InputFrame.make(Vector2.ZERO, InputFrame.Act.PLANT)
	return f


## Where a goal that moves about is: where to pounce on the kite or wait for
## it, near enough to the boars for them to mind, the table on the way.
static func haunt(world: SimWorld, g: MissionGoal) -> Vector3:
	if g.kind == MissionGoal.Kind.LETTERS and world.letters != null:
		return world.letters.next_uncollected(world.dogs[0].position)
	if g.kind == MissionGoal.Kind.BOAR:
		return world.boars.pos
	if g.kind == MissionGoal.Kind.OLLIE:
		return _bar(world)
	if g.kind == MissionGoal.Kind.SPARKS:
		return _by_a_devil(world)
	if g.kind == MissionGoal.Kind.CHAIRS:
		return _behind_the_chairs(world)
	if g.kind == MissionGoal.Kind.DOMINO:
		return BotSpots.table_on_the_way(world)
	var sim := world.kite
	return sim.pos if sim.low() else (sim.land + sim.haul) * 0.5


## Beside the devil her human comes to next.
static func _by_a_devil(world: SimWorld) -> Vector3:
	var sim := world.cremada
	var best := INF
	var out := sim.at[0]
	for i in sim.at.size():
		var gap := flat(world.humans[0].position - sim.at[i]).length()
		if gap < best and sim.rest[i] <= 0.0 and sim.state[i] != CremadaSim.Devil.SIT:
			best = gap
			out = sim.at[i] + (world.dogs[0].position - sim.at[i]).normalized() * 1.1
	return out


## Runs `away` from her human till she is `out` from them, and digs in.
static func _hold(world: SimWorld, away: Vector2, out: float) -> InputFrame:
	if flat(world.dogs[0].position - world.humans[0].position).dot(away) > out:
		return InputFrame.make(Vector2.ZERO, InputFrame.Act.PLANT)
	return InputFrame.make(away, InputFrame.Act.SPRINT)


## The waiting spot nearest the dog, beside a lane, open ground.
static func lane_spot(world: SimWorld, nav: BotNav) -> Vector3:
	var hz := world.hazards
	var dog := world.dogs[0].position
	var best := Vector3.INF
	var best_d := INF
	for i in hz.routes.size():
		var rt: Array = hz.routes[i]
		var off := HazardSim.radius_of(hz.kinds[i]) + DogSim.RADIUS + NEAR_WAIT
		for k in rt.size() - 1:
			var a: Vector3 = rt[k]
			var b: Vector3 = rt[k + 1]
			var along := flat(b - a)
			if along.length() < 1.0:
				continue
			var side := Vector2(-along.y, along.x).normalized() * off
			for f: float in [0.3, 0.5, 0.7]:
				var mid := a.lerp(b, f)
				for sgn: float in [1.0, -1.0]:
					var p := mid + Vector3(side.x, 0.0, side.y) * sgn
					p.y = dog.y
					var d := dog.distance_to(p)
					if d < best_d and lane_clear(world, p, off - 0.05) and nav.open_at(p):
						best = p
						best_d = d
	return best


## No vehicle lane passes nearer p than `clear`.
static func lane_clear(world: SimWorld, p: Vector3, clear: float) -> bool:
	for rt: Array in world.hazards.routes:
		for k in rt.size() - 1:
			var a: Vector3 = rt[k]
			var b: Vector3 = rt[k + 1]
			var q := Geometry2D.get_closest_point_to_segment(flat(p), flat(a), flat(b))
			if (q - flat(p)).length() < clear:
				return false
	return true


static func flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


## Whether a try at a goal of `kind`, `steps` of path away, lasts longer.
static func takes_long(kind: MissionGoal.Kind, steps: int) -> bool:
	# a visit is only the way there: from the end of a pier, a swim across the bay
	var far := kind in [MissionGoal.Kind.SCATTER, MissionGoal.Kind.VISIT] and steps > FAR_BIRDS
	return far or kind in LONG_TRIES
