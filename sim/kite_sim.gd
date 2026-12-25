class_name KiteSim
extends RefCounted
## The stunt kite over the beach (docs/specs/kite.md), after PoLR 1's: it flies
## over the water until the breeze drops, stalls, dives across the walk, skids
## along the sand while its flyer hauls it back and climbs again. A human it
## comes down on is wrapped in it. The dog pins it with her paws, or barks it
## back into the air, or keeps them out from under it.

enum Phase { FLY, STALL, DIVE, SKID, PINNED, CLIMB }

const FLYER := "kite_flyer"
const HOME := "kite_home"
const LAND := "kite_land"
const HAUL := "kite_haul"
const FLY_TIME := 7.0  # s, up there: the way is clear
const STALL_TIME := 1.2  # s it flutters and he shouts: the warning
const DIVE_TIME := 1.3  # s
const SKID_TIME := 3.0  # s along the sand
const PIN_TIME := 2.4  # s under her paws
const CLIMB_TIME := 1.5  # s
const LOW := 1.3  # m, under this it can catch a human
const REACH := 0.85  # m, half its wings
const PAW := 1.0  # m from its middle
const NOTICE := 3.0  # m round where it lands, for whoever holds them back
const BARK := 7.0  # m from where it comes down: near enough to startle him
const THROWN := 1.6  # m
const SWOOP := 1.8  # m to the side as it dives
const HOP := 0.35  # m it bounces as it skids

var home := Vector3.ZERO
var land := Vector3.ZERO
var haul := Vector3.ZERO
var flyer := Vector3.ZERO
var pos := Vector3.ZERO
var phase := Phase.FLY
var phase_ticks := 0
## Per pair: times wrapped in it, a crack each.
var hits := PackedInt32Array()
## Times a dog pinned it, and barked it up again.
var caught := 0
var barked := 0
## The dog who has it, -1 for none.
var by := -1
var _from := Vector3.ZERO
var _hit := false
var _woofs := PackedInt32Array()


func _init(at: Array[Vector3], pairs: int) -> void:
	flyer = at[0]
	home = at[1]
	land = at[2]
	haul = at[3]
	pos = home
	hits.resize(pairs)
	_woofs.resize(pairs)


## The flyer, the kite's place in the sky, where it comes down and where it is
## hauled to; nothing where a layout has no kite.
static func spots_of(layout: Layout) -> Array[Vector3]:
	var at: Array[Vector3] = []
	for id: String in [FLYER, HOME, LAND, HAUL]:
		if not layout.anchors.has(id):
			return [] as Array[Vector3]
		at.append(layout.anchors[id])
	return at


static func length(p: Phase) -> float:
	match p:
		Phase.FLY:
			return FLY_TIME
		Phase.STALL:
			return STALL_TIME
		Phase.DIVE:
			return DIVE_TIME
		Phase.SKID:
			return SKID_TIME
		Phase.PINNED:
			return PIN_TIME
	return CLIMB_TIME


## How far through the present phase it is, 0 to 1.
func share() -> float:
	return minf(phase_ticks * SimClock.DT / length(phase), 1.0)


## Low enough to wrap somebody up.
func low() -> bool:
	return (phase == Phase.DIVE or phase == Phase.SKID) and pos.y - land.y < LOW


## Seconds until it is down; 0 while it is, INF while it climbs away.
func until_down() -> float:
	var left := length(phase) - phase_ticks * SimClock.DT
	match phase:
		Phase.FLY:
			return left + STALL_TIME + DIVE_TIME
		Phase.STALL:
			return left + DIVE_TIME
		Phase.DIVE:
			return left
		Phase.CLIMB:
			return INF
	return 0.0


## How far `p` is from the ground it comes down on and skids over, m.
func gap(p: Vector3) -> float:
	var on := Geometry2D.get_closest_point_to_segment(
		Vector2(p.x, p.z), Vector2(land.x, land.z), Vector2(haul.x, haul.z)
	)
	return maxf(on.distance_to(Vector2(p.x, p.z)) - REACH - HumanSim.RADIUS, 0.0)


func step(world: SimWorld) -> void:
	phase_ticks += 1
	if phase_ticks * SimClock.DT >= length(phase):
		_next()
	_fly()
	for i in world.dogs.size():
		var woofs := world.dogs[i].woofs
		var barks := woofs != _woofs[i]
		_woofs[i] = woofs
		var heard := barks and gap(world.dogs[i].position) < BARK
		if heard and phase in [Phase.STALL, Phase.DIVE, Phase.SKID]:
			barked += 1
			_enter(Phase.CLIMB)
		elif phase == Phase.SKID and _near(world.dogs[i].position, PAW):
			caught += 1
			by = i
			_enter(Phase.PINNED)
	if not low() or _hit:
		return
	for i in world.humans.size():
		if _near(world.humans[i].position, REACH + HumanSim.RADIUS):
			_wrap(world, i)
			return


func write_state(out: StreamPeerBuffer) -> void:
	out.put_u8(phase)
	out.put_32(phase_ticks)
	out.put_32(caught)
	out.put_32(barked)
	out.put_8(by)
	out.put_u8(1 if _hit else 0)
	for k in hits:
		out.put_32(k)
	for v: Vector3 in [pos, _from]:
		out.put_double(v.x)
		out.put_double(v.y)
		out.put_double(v.z)


func _next() -> void:
	match phase:
		Phase.FLY:
			_enter(Phase.STALL)
		Phase.STALL:
			_enter(Phase.DIVE)
		Phase.DIVE:
			_enter(Phase.SKID)
		Phase.SKID, Phase.PINNED:
			_enter(Phase.CLIMB)
		Phase.CLIMB:
			_hit = false
			_enter(Phase.FLY)


func _enter(p: Phase) -> void:
	phase = p
	phase_ticks = 0
	_from = pos
	if p == Phase.CLIMB:
		by = -1


func _fly() -> void:
	var f := share()
	match phase:
		Phase.FLY:
			pos = home
		Phase.STALL:
			pos = home + Vector3.DOWN * (1.2 * f * f)
		Phase.DIVE:
			var way := land - _from
			var side := Vector3(-way.z, 0.0, way.x).normalized()
			pos = _from.lerp(land, f) + side * (SWOOP * SimMath.sin(f * TAU))
			pos.y = lerpf(_from.y, land.y, f * f)
		Phase.SKID:
			pos = _from.lerp(haul, f)
			pos.y = land.y + HOP * absf(SimMath.sin(f * 5.0 * PI)) * (1.0 - f)
		Phase.PINNED:
			pos = Vector3(_from.x, land.y, _from.z)
		Phase.CLIMB:
			var g := f * f * (3.0 - 2.0 * f)
			pos = _from.lerp(home, g)


func _near(p: Vector3, reach: float) -> bool:
	return Vector2(p.x - pos.x, p.z - pos.z).length() < reach


## Head first into a red and yellow sail.
func _wrap(world: SimWorld, i: int) -> void:
	_hit = true
	hits[i] += 1
	var h := world.humans[i]
	var off := Vector3(h.position.x - pos.x, 0.0, h.position.z - pos.z)
	var way := off.normalized() if off.length() > 0.01 else -h.facing
	world.autopilots[i].stumble_to(h, h.position + way * THROWN)
