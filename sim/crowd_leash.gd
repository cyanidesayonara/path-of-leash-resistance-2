class_name CrowdLeash
extends RefCounted
## A leash across the way of passersby (docs/specs/people.md, The leash in a crowd): a
## body turns it aside for a moment, then whoever it is steps over it, or lifts it over
## their head, and it is free. It is never held by a crowd: that is for posts. A leash
## whipped tight across their shins trips them up.

const LOOKS := 4  # ticks from one look to the next
const WALKS_FOR := 0.3  # s it lies against somebody who walks before they step over it
const STANDS_FOR := 0.9  # s, and somebody who stands there
const TIGHT := 0.9  # of its length, when it is in their way at all
const OVER := 0.7  # s to step over it
const CLEAR := 0.5  # m off it, before they are in its way again
const TOUCH := 0.42  # m from their middle
const SHIN := 0.75  # m, no higher and it trips them
const WHIP := 3.4  # m/s across them
const REELS := 1.5  # s

## Per passerby: s the leash has lain against them, s they have left to get over it, s
## they have left to find their feet.
var held := PackedFloat32Array()
var over := PackedFloat32Array()
var reel := PackedFloat32Array()
var high := PackedByteArray()  # 1, it goes over their head
var trips := 0


func _init(count: int) -> void:
	held.resize(count)
	over.resize(count)
	reel.resize(count)
	high.resize(count)


## Whether the leash goes past them as if they were not there.
func passes(i: int) -> bool:
	return over[i] > 0.0 or reel[i] > 0.0


func reeling(i: int) -> bool:
	return reel[i] > 0.0


func slowed(i: int) -> float:
	return 0.5 if over[i] > 0.0 else 1.0


func step(world: SimWorld, c: CrowdSim, dt: float, tick: int) -> void:
	for i in c.size():
		if c.reach[i] != CrowdSim.NEAR or (tick + i) % LOOKS != 0:
			continue
		var span := dt * LOOKS
		reel[i] = maxf(0.0, reel[i] - span)
		var at := _nearest(world, c.pos[i])
		if over[i] > 0.0:
			over[i] = maxf(0.0, over[i] - span)
			if over[i] == 0.0 and at.x < CLEAR:
				over[i] = span  # still astride it
			continue
		if at.x > TOUCH or c.still[i] == CrowdSim.Still.SITS or reel[i] > 0.0:
			held[i] = 0.0
			continue
		if at.z > WHIP and at.y < SHIN and not c.settled(i):
			reel[i] = REELS
			trips += 1
			held[i] = 0.0
			continue
		held[i] += span
		var walks := c.still[i] == CrowdSim.Still.WALKS
		if held[i] > (WALKS_FOR if walks else STANDS_FOR):
			held[i] = 0.0
			over[i] = OVER
			high[i] = 1 if at.y > SHIN else 0


## The nearest tight leash to `p`: how far, how high over their feet, and how fast it
## comes at them (m/s).
static func _nearest(world: SimWorld, p: Vector3) -> Vector3:
	var best := Vector3(INF, 0.0, 0.0)
	for rope in world.ropes:
		if rope.stretch < TIGHT:
			continue
		var here := Vector2(p.x, p.z)
		for j in range(1, RopeSim.N):
			var a := rope.points[j - 1]
			var b := rope.points[j]
			if absf(a.x - p.x) > 1.0 or absf(a.z - p.z) > 1.0:
				continue
			var q := Geometry2D.get_closest_point_to_segment(
				here, Vector2(a.x, a.z), Vector2(b.x, b.z)
			)
			var off := q.distance_to(here)
			var up := (a.y + b.y) * 0.5 - p.y
			if off >= best.x or up < -0.3 or up > CrowdSim.HUMAN_HEIGHT:
				continue
			var fast := rope.points[j] - rope.prev[j]
			best = Vector3(off, up, Vector2(fast.x, fast.z).length() * SimClock.HZ)
	return best


func write_state(out: StreamPeerBuffer) -> void:
	for i in held.size():
		if held[i] > 0.0 or over[i] > 0.0 or reel[i] > 0.0:
			out.put_32(i)
			out.put_float(held[i])
			out.put_float(over[i])
			out.put_float(reel[i])
