class_name CapgrosSim
extends RefCounted
## The capgrossos, the big-heads who go with the giants of the Festa Major
## (docs/specs/festa-de-gracia.md): three of them skip round the giants with
## straw brooms. One goes after a dog who comes near, and a taut leash across
## the shins sits any of them down. GegantSim says where the giants are.

enum State { SKIP, CHASE, SIT }

const COUNT := 3
const MIDDLE := 1  # of the band
const RADIUS := 0.26  # m
const TALL := 1.5  # m
const RING := 4.7  # m from the middle of the giants and their band
const SKIP_SPEED := 2.1  # m/s along the ring
const CATCH_UP := 3.0  # m/s back to it
const CHASE_SPEED := 3.7  # m/s, and a dog runs faster
const SEES := 4.0  # m
const TETHER := 9.0  # m from the giants, as far as one goes after a dog
const CHASE_TIME := 4.0  # s
const REACH := 0.95  # m, a broom's
const REST := 6.0  # s before the same one goes after anybody again
const SIT_TIME := 3.0  # s
const TAUT := 0.97  # of the reel, for a leash to trip one
const SHIN := 0.14  # m from the legs to the leash
const KNEE := 0.75  # m, above this a leash goes over them

var at: Array[Vector3] = []
var state := PackedByteArray()
## What is left of the chase or of the sit, and of the rest after a chase, s.
var left := PackedFloat64Array()
var rest := PackedFloat64Array()
## The dog each is after, -1 for none.
var after := PackedInt32Array()
## Per pair: how often its leash sat one down, and its dog got the broom.
var tumbles := PackedInt32Array()
var swats := PackedInt32Array()
var _turn := 0.0


func _init(g: GegantSim, pairs: int) -> void:
	state.resize(COUNT)
	left.resize(COUNT)
	rest.resize(COUNT)
	after.resize(COUNT)
	after.fill(-1)
	tumbles.resize(pairs)
	swats.resize(pairs)
	for i in COUNT:
		at.append(_place(g, i))


func step(world: SimWorld, dt: float) -> void:
	var g := world.gegant
	_turn = fposmod(_turn + SKIP_SPEED / RING * dt, TAU)
	for i in COUNT:
		left[i] = maxf(0.0, left[i] - dt)
		rest[i] = maxf(0.0, rest[i] - dt)
		match state[i]:
			State.SKIP:
				_go(world, i, _place(g, i), CATCH_UP * dt)
				if rest[i] <= 0.0:
					_look_round(world, i)
			State.CHASE:
				_chase(world, i, dt)
			State.SIT:
				if left[i] <= 0.0:
					state[i] = State.SKIP
		if state[i] != State.SIT:
			_trip(world, i)


func append_bodies(out: Array[Vector4]) -> void:
	for i in COUNT:
		if state[i] != State.SIT:  # the leash that did it runs free over them
			out.append(Vector4(at[i].x, at[i].y + TALL, at[i].z, RADIUS))


func write_state(out: StreamPeerBuffer) -> void:
	out.put_double(_turn)
	for i in COUNT:
		out.put_double(at[i].x)
		out.put_double(at[i].y)
		out.put_double(at[i].z)
		out.put_u8(state[i])
		out.put_double(left[i])
		out.put_double(rest[i])
		out.put_32(after[i])
	for p in tumbles.size():
		out.put_32(tumbles[p])
		out.put_32(swats[p])


func _look_round(world: SimWorld, i: int) -> void:
	for d in world.dogs.size():
		if after.has(d):
			continue  # one broom to a dog
		if _flat(world.dogs[d].position, at[i]) < SEES:
			state[i] = State.CHASE
			left[i] = CHASE_TIME
			after[i] = d
			return


func _chase(world: SimWorld, i: int, dt: float) -> void:
	var dog := world.dogs[after[i]].position
	var caught := _flat(dog, at[i]) < REACH
	if caught:
		swats[after[i]] += 1
	if caught or left[i] <= 0.0 or _flat(at[i], world.gegant.pos) > TETHER:
		state[i] = State.SKIP
		rest[i] = REST
		after[i] = -1
		return
	_go(world, i, dog, CHASE_SPEED * dt)


## Up to `far` towards `to`, round whoever and whatever stands in between.
func _go(world: SimWorld, i: int, to: Vector3, far: float) -> void:
	var p := at[i].move_toward(Vector3(to.x, at[i].y, to.z), far)
	var g := world.gegant
	p = _clear(p, g.pos, GegantSim.SKIRT_RADIUS)
	p = _clear(p, g.partner, GegantSim.SKIRT_RADIUS)
	for one in g.band:
		p = _clear(p, one, GegantSim.PLAYER.x)
	for h in world.humans:
		p = _clear(p, h.position, HumanSim.RADIUS)
	for k in COUNT:
		if k != i:
			p = _clear(p, at[k], RADIUS)
	p = Collide.push_out_near(world.solid_grid, p, RADIUS, TALL)
	p.y = Collide.floor_near(world.solid_grid, p, p.y)
	at[i] = p


func _trip(world: SimWorld, i: int) -> void:
	for r in world.ropes.size():
		var rope := world.ropes[r]
		if rope.stretch < TAUT:
			continue
		for p in rope.points:
			if p.y - at[i].y < KNEE and _flat(p, at[i]) < RADIUS + SHIN:
				state[i] = State.SIT
				left[i] = SIT_TIME
				rest[i] = REST
				after[i] = -1
				tumbles[r] += 1
				return


## The `i`th place on the ring, which goes round what the giants and the band
## take up between them.
func _place(g: GegantSim, i: int) -> Vector3:
	var a := _turn + TAU * i / COUNT
	var middle := (g.partner + g.band[MIDDLE]) * 0.5
	return middle + Vector3(SimMath.cos(a), 0.0, SimMath.sin(a)) * RING


static func _clear(p: Vector3, of: Vector3, wide: float) -> Vector3:
	var off := Vector2(p.x - of.x, p.z - of.z)
	var need := wide + RADIUS
	if off.length_squared() >= need * need:
		return p
	off = off.normalized() * need if off.length_squared() > 1e-9 else Vector2(need, 0.0)
	return Vector3(of.x + off.x, p.y, of.z + off.y)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
