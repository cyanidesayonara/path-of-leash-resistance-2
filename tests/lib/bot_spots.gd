class_name BotSpots
extends RefCounted
## Where a mission bot stands (backlog T13): beside a spot for its
## business, short of a lamppost to walk her human into, and which solids
## stand within a fling of a pole.

const LONG := 2.5  # m, half of it: a wall, not a prop
const LEVEL := 1.5  # m, a foot further off than this is on another floor
const ROUND := 60.0  # m added to a place with something in the straight way there


## A point MissionBot.SPOT_GAP off s's footprint, on the side facing `from`
## or the nearest to it with the floor s stands on: a bench at the edge of a
## terrace has nothing in front of it, and a niche has no way in.
static func beside(s: Solid, from: Vector3, nav: BotNav) -> Vector3:
	var by := _nearest(s, from)
	var dir := Vector3(from.x - by.x, 0.0, from.z - by.z)
	dir = dir.normalized() if dir.length_squared() > 1e-6 else Vector3.RIGHT
	for turn: float in [0.0, 0.5, -0.5, PI, 2.3, -2.3, 1.6, -1.6, 1.0, -1.0]:
		var way := dir.rotated(Vector3.UP, turn)
		var p := _off(s, by, way)
		var out := p + way * (BotNav.CLEAR - MissionBot.SPOT_GAP + 0.02)
		# not on a ledge either: nobody gets round to one
		var level := true
		for far: float in [0.0, 1.0, 3.0]:
			var low := Collide.floor_near(nav.grid, out + way * (far * BotNav.CLEAR), -INF)
			level = level and absf(low - p.y) <= Collide.STEP_UP
		if not level:
			continue
		var free := Collide.push_out_near(nav.grid, out, BotNav.CLEAR, BotNav.BODY_HEIGHT)
		if free.is_equal_approx(out) and not nav.in_niche(out):
			return p
	return _off(s, by, dir)


## The middle of a prop, and of a long wall the place in it nearest `from`:
## from its middle, she would dither between its two ends.
static func _nearest(s: Solid, from: Vector3) -> Vector3:
	var mid := Vector3(s.center.x, s.bottom(), s.center.z)
	if s.kind.shape == KindRecord.Shape.POLE or s.half.x < LONG:
		return mid
	var along := Vector3(s.cos_yaw, 0.0, -s.sin_yaw)
	var room := s.half.x - LONG * 0.5
	return mid + along * clampf((from - mid).dot(along), -room, room)


static func _off(s: Solid, by: Vector3, dir: Vector3) -> Vector3:
	var p := by
	for _i in 200:
		if Collide.gap(s, p) >= MissionBot.SPOT_GAP:
			break
		p += dir * 0.05
	return p


## The solid standing at c, ground left out.
static func solid_at(layout: Layout, c: Vector3) -> Solid:
	for s in layout.solids:
		if s.center == c and s.kind.shape != KindRecord.Shape.GROUND:
			return s
	return null


## A solid the human would hit, from `from` to `reach` off a pole's edge.
static func wall_by(world: SimWorld, c: Vector3, r: float, from: float, reach: float) -> Solid:
	var near := PackedInt32Array()
	world.solid_grid.near(c.x, c.z, 0.0, r + reach, near)
	for i in near:
		var s := world.solid_grid.solids[i]
		if s.kind.shape == KindRecord.Shape.GROUND or not s.kind.is_solid():
			continue
		if s.top() < c.y + Collide.STEP_UP + 0.2 or s.bottom() > c.y + HumanSim.HEIGHT:
			continue
		var g := Collide.gap(s, c)
		if g > r + from and g < r + reach:
			return s
	return null


## Where to stand her human so that the way to their next route point runs
## through a lamppost: the nearest such spot on open ground, but for those
## `failed` before.
static func bonk_spot(world: SimWorld, nav: BotNav, failed: Array[Vector3]) -> Vector3:
	var h := world.humans[0]
	if h.arrived or h.next >= h.route.size():
		return Vector3.INF
	var want := h.route[h.next]
	var obs := world.rope_obstacles
	var best := Vector3.INF
	var best_d := INF
	for o in obs.size():
		if not HumanAutopilot.meets(obs, o, h.position.y):
			continue
		if absf(obs.bottom[o] - h.position.y) > LEVEL:  # a palm down on the beach, seen from the cliff
			continue
		var c := Vector3(obs.center[o].x, h.position.y, obs.center[o].y)
		var along := flat(want - c)
		if along.length() < MissionBreakBot.BONK_ROOM:
			continue
		var spot := c - Vector3(along.x, 0.0, along.y).normalized() * MissionBreakBot.BONK_RUN
		if failed.any(func(f: Vector3) -> bool: return flat(f - spot).length() < 0.5):
			continue
		var d := flat(spot - h.position).length()
		d += 0.0 if nav.straight(h.position, spot) else ROUND
		if d < best_d and nav.open_at(spot) and nav.open_at(c.lerp(spot, 0.5)):
			best = spot
			best_d = d
	return best


## The nearest tall pole to p (with a blocking solid beside it if
## `walled`) not tried yet; -1 if none within MissionBot.POLE_SEEK.
static func near_pole(
	world: SimWorld, layout: Layout, nav: BotNav, tried: Array[int], p: Vector3, walled: bool
) -> int:
	var obs := world.rope_obstacles
	var here := flat(p)
	var best := -1
	# a goal's whirl takes a pole near; a break goes wherever there is one
	var seek := MissionBot.POLE_SEEK if not walled else MissionBot.BREAK_SEEK
	var best_d := seek
	for o in obs.near(here - Vector2(seek, seek), here + Vector2(seek, seek), 0.0):
		if (
			not obs.is_pole(o)
			or (
				obs.top[o]
				< layout.ground_y + (MissionBot.BOLLARD_TOP if walled else MissionBot.POLE_TOP)
			)
			or o in tried
		):
			continue
		var d := (obs.center[o] - here).length()
		var c := Vector3(obs.center[o].x, p.y, obs.center[o].y)
		if walled and not nav.straight(p, c.move_toward(p, obs.radius[o] + 1.0)):
			d += ROUND
		if d >= best_d:
			continue
		if not nav.open_at(c + Vector3(obs.radius[o] + 0.9, 0.0, 0.0)):
			if not nav.open_at(c - Vector3(obs.radius[o] + 0.9, 0.0, 0.0)):
				continue
		if nav.stacked() and not _room_round(nav, c, obs.radius[o], obs.bottom[o]):
			continue
		# a whirl for a goal keeps clear of anything a fling could slam into,
		# however close; a break wants a solid with room to lap between
		var wall := (
			wall_by(world, c, obs.radius[o], MissionBot.LAP_ROOM, MissionBot.WALL_NEAR)
			if walled
			else wall_by(
				world, c, obs.radius[o], 0.0, 1.0 if nav.stacked() else MissionBot.FLING_REACH
			)
		)
		if walled == (wall == null):
			continue
		best = o
		best_d = d
	return best


## Whether there is none for a goal's whirl where she is.
static func no_pole(world: SimWorld, layout: Layout, nav: BotNav) -> bool:
	var none: Array[int] = []
	return near_pole(world, layout, nav, none, world.dogs[0].position, false) < 0


## In a house of floors: a pole on hers, with room to lap it all the way round.
static func _room_round(nav: BotNav, c: Vector3, radius: float, foot: float) -> bool:
	if absf(foot - c.y) > LEVEL:
		return false
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		if not nav.open_at(c + way * (radius + 0.9)):
			return false
	return true


static func flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


## The nearest domino table her human's walk goes by, to pick the goal there.
static func table_on_the_way(world: SimWorld) -> Vector3:
	var dog := world.dogs[0].position
	var route := world.humans[0].route
	var best := Vector3.INF
	for t in world.domino.tables:
		if t.distance_to(dog) >= best.distance_to(dog):
			continue
		for i in route.size() - 1:
			var by := Geometry3D.get_closest_point_to_segment(t, route[i], route[i + 1])
			if by.distance_to(t) < DominoSim.NOTICE:
				best = t
				break
	return best


## Where goal g's work is, for picking the next.
static func where(world: SimWorld, g: MissionGoal) -> Vector3:
	var at := g.at
	match g.kind:
		MissionGoal.Kind.SNIFF, MissionGoal.Kind.MARK, MissionGoal.Kind.DIG, MissionGoal.Kind.FIND:
			var s := business(world, g)
			at = s.center if s != null else world.dogs[0].position
		MissionGoal.Kind.SCATTER:
			at = world.flock.spots[world.flock.spot] if world.flock != null else Vector3.INF
		MissionGoal.Kind.BOOP:
			at = world.petanca.boule if world.petanca != null else Vector3.INF
		MissionGoal.Kind.ROSETTE, MissionGoal.Kind.WRAP_GEGANT:
			at = world.gegant.pos if world.gegant != null else Vector3.INF
		_ when g.kind == MissionGoal.Kind.DOMINO or g.kind in BotTraffic.HAUNTS:
			at = BotTraffic.haunt(world, g)
		MissionGoal.Kind.PEST:
			at = BotPests.nearest(world, g)
		MissionGoal.Kind.WHIRL, MissionGoal.Kind.NEAR_MISS:
			at = world.dogs[0].position
	return at


## The nearest letter left, one on her human's floor before any other's.
static func letter(world: SimWorld) -> Vector3:
	var best := Vector3.INF
	var least := INF
	for k in world.letters.spots.size():
		var at := world.letters.spots[k]
		if world.letters.taken[k] != 0:
			continue
		var gap := at.distance_to(world.dogs[0].position)
		if absf(at.y - world.humans[0].position.y) > MissionBot.STOREY:
			gap += 1000.0
		if Collide.slide_near(world.solid_grid, at) != Vector3.ZERO:
			gap += 100.0  # it takes them off this floor: the others first
		if gap < least:
			least = gap
			best = at
	return best


## A business goal's spot: the one it names, else the nearest that offers its
## act and the dog has not done it at.
static func business(world: SimWorld, g: MissionGoal) -> Solid:
	if g.solid != null:
		return g.solid
	var find := g.kind == MissionGoal.Kind.FIND  # no peeking: patch by patch
	var act: int = DogBusiness.Act.DIG if find else MissionGoal.ACTS[g.kind]
	var b := world.business
	var best: Solid = null
	var best_d := INF
	for k in b.spots.size():
		var s := b.spots[k]
		if s.kind.business & act == 0 or b.done[0][k] & act != 0:
			continue
		if find and s.kind.id != BuriedFind.KIND:
			continue
		var d := world.dogs[0].position.distance_to(s.center)
		if d < best_d:
			best = s
			best_d = d
	return best
