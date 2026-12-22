class_name CrowdMinds
extends RefCounted
## What passersby do besides walk their route (docs/specs/dog-traits.md):
## leave it to coo over a dog everyone loves, and jump back from a bark.
## Dog walkers have their hands full and do neither.

enum Mind { OWN, COMING, COOING, STARTLED }

const CALLS := 6.0  # m, how far off they notice her
const STANDS := 1.0  # m/s, slower than this she is standing there
const MOST := 5  # round one dog
const RING := 1.15  # m from her
const LOST := 2.2  # m, she has moved off
const HURRY := 1.7  # m/s, to get to her
const COMES_FOR := 5.0  # s, before they give up
const COOS_FOR := 8.0  # s
const SATED := 25.0  # s before anyone does it again
const ASTRAY := 6.0  # s of that they still walk round things, on the way back
const ELBOW := 0.62  # m between two of them
const JUMP := 2.6  # m/s, straight back
const JUMPS_FOR := 0.6  # s
const LEVEL := 1.2  # m, up or down, is another floor
## How fast somebody they stand in the way of gets round them.
const SQUEEZE := 0.7  # m/s

## Per passerby.
var mind := PackedByteArray()
var left := PackedFloat64Array()
var sated := PackedFloat64Array()
var who := PackedInt32Array()


func _init(count: int) -> void:
	mind.resize(count)
	left.resize(count)
	sated.resize(count)
	who.resize(count)


## Whether passerby `i` walks their own route this tick.
func own(i: int) -> bool:
	return mind[i] == Mind.OWN


## Standing or hurrying where they are not expected: in the way.
func in_the_way(i: int) -> bool:
	return mind[i] == Mind.COMING or mind[i] == Mind.COOING


func step(world: SimWorld, dt: float) -> void:
	var c := world.crowd
	for k in world.dogs.size():
		if world.dogs[k].loved:
			_call(c, world.dogs[k], k)
	for i in mind.size():
		if mind[i] == Mind.OWN:
			if sated[i] > 0.0:
				sated[i] = maxf(0.0, sated[i] - dt)
				if sated[i] > SATED - ASTRAY:
					_settle(world, i)
			continue
		left[i] -= dt
		var was := c.pos[i]
		if mind[i] == Mind.STARTLED:
			c.pos[i] -= c.facing[i] * (JUMP * dt)
			if left[i] <= 0.0:
				_leave(i)
		else:
			_adore(c, world.dogs[who[i]], i, dt)
		if c.pos[i] != was:
			_settle(world, i)
	for h in world.humans.size():
		if h < world.whirls.size() and not world.whirls[h].is_active():
			_squeeze(world, world.humans[h], dt)


## A bark at `from`: everyone within `reach` of it jumps back.
func startle(c: CrowdSim, from: Vector3, reach: float) -> int:
	var jumped := 0
	for i in mind.size():
		var to := Vector3(from.x - c.pos[i].x, 0.0, from.z - c.pos[i].z)
		var gap := to.length()
		if c.is_walker[i] == 1 or gap > reach or gap < 1e-3 or absf(from.y - c.pos[i].y) > LEVEL:
			continue
		mind[i] = Mind.STARTLED
		left[i] = JUMPS_FOR
		c.facing[i] = to / gap
		jumped += 1
	return jumped


## The nearest of them round `p` who is in the way within `reach`, or -1.
func round(c: CrowdSim, p: Vector3, reach: float) -> int:
	var best := -1
	for i in mind.size():
		if in_the_way(i) and absf(c.pos[i].y - p.y) < LEVEL:
			var gap := _flat(c.pos[i], p)
			if gap < reach:
				reach = gap
				best = i
	return best


func write_state(out: StreamPeerBuffer) -> void:
	for i in mind.size():
		if mind[i] != Mind.OWN or sated[i] > 0.0:
			out.put_32(i)
			out.put_u8(mind[i])
			out.put_u8(who[i])
			out.put_double(left[i])
			out.put_double(sated[i])


## She stands there and whoever is near, up to MOST of them, comes over.
func _call(c: CrowdSim, dog: DogSim, k: int) -> void:
	if Vector2(dog.velocity.x, dog.velocity.z).length() > STANDS or dog.air_left > 0.0:
		return
	var room := MOST
	for i in mind.size():
		if in_the_way(i) and who[i] == k:
			room -= 1
	for i in mind.size():
		if room <= 0:
			return
		if mind[i] != Mind.OWN or sated[i] > 0.0 or c.is_walker[i] == 1:
			continue
		if _flat(c.pos[i], dog.position) > CALLS or absf(c.pos[i].y - dog.position.y) > LEVEL:
			continue
		mind[i] = Mind.COMING
		who[i] = k
		left[i] = COMES_FOR
		room -= 1


func _adore(c: CrowdSim, dog: DogSim, i: int, dt: float) -> void:
	var to := Vector3(dog.position.x - c.pos[i].x, 0.0, dog.position.z - c.pos[i].z)
	var gap := to.length()
	if left[i] <= 0.0 or not dog.loved or gap > (LOST if mind[i] == Mind.COOING else CALLS + 1.0):
		_leave(i)
		return
	if gap > 1e-3:
		c.facing[i] = to / gap
	if mind[i] == Mind.COMING:
		if gap <= RING:
			mind[i] = Mind.COOING
			left[i] = COOS_FOR
		else:
			c.pos[i] += c.facing[i] * minf(HURRY * dt, gap - RING + 1e-3)
	for j in mind.size():
		if j == i or not in_the_way(j):
			continue
		var off := Vector3(c.pos[i].x - c.pos[j].x, 0.0, c.pos[i].z - c.pos[j].z)
		var apart := off.length()
		if apart < ELBOW and apart > 1e-3:
			c.pos[i] += off / apart * minf(ELBOW - apart, HURRY * dt)


func _leave(i: int) -> void:
	mind[i] = Mind.OWN
	sated[i] = SATED


## Round what is solid and on the floor: their route never needed it.
func _settle(world: SimWorld, i: int) -> void:
	var c := world.crowd
	var p := Collide.push_out_near(
		world.solid_grid, c.pos[i], CrowdSim.HUMAN_RADIUS, CrowdSim.HUMAN_HEIGHT
	)
	p.y = Collide.floor_near(world.solid_grid, p, p.y)
	c.pos[i] = p


## Your human cannot walk through them, but edges round.
func _squeeze(world: SimWorld, human: HumanSim, dt: float) -> void:
	var c := world.crowd
	var clear := HumanSim.RADIUS + CrowdSim.HUMAN_RADIUS
	var moved := false
	for i in mind.size():
		if not in_the_way(i) or absf(c.pos[i].y - human.position.y) > LEVEL:
			continue
		var off := Vector3(human.position.x - c.pos[i].x, 0.0, human.position.z - c.pos[i].z)
		var gap := off.length()
		if gap >= clear or gap < 1e-3:
			continue
		var out := off / gap
		var aside := Vector3(-out.z, 0.0, out.x)
		if aside.dot(human.facing) < 0.0:
			aside = -aside
		human.position += out * (clear - gap) + aside * (SQUEEZE * dt)
		moved = true
	if moved:
		human.collide(world.solid_grid)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
