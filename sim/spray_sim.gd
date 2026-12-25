class_name SpraySim
extends RefCounted
## The muralist at the Three Chimneys (docs/specs/sant-adria.md), after PoLR
## 1's: she shakes her can, sprays a burst across the walk and steps back to
## look, by the clock, whoever comes. A human in the cloud gets a faceful and
## the phone a knock. The dog times it: held back while she sprays, hurried
## through while she looks. A dog in the cloud comes out in her color.

enum Phase { LOOK, SHAKE, SPRAY }

const ZONE := "spray_zone"
const CAN := "spray_can"
const LOOK_TIME := 3.4  # s she stands back: the way is clear
const SHAKE_TIME := 1.8  # s the can rattles: the warning
const SPRAY_TIME := 1.6  # s
const CYCLE := LOOK_TIME + SHAKE_TIME + SPRAY_TIME
const ROUND := int(CYCLE * SimClock.HZ + 0.5)  # ticks
const RADIUS := 1.7  # m, the cloud
const NEAR := 4.5  # m, a human this near had to be kept out of it
const COLORS := 5
const BACK_OFF := 2.4  # m they reel back

## The middle of the cloud, on the ground, and where she stands.
var zone := Vector3.ZERO
var can := Vector3.ZERO
## Per pair: facefuls, a crack each, and the dog's color, 0 for her own.
var hits := PackedInt32Array()
var dyed := PackedInt32Array()
## Bursts that went off with a human near and nobody in them.
var clean := 0
var tick := 0
var _was_near := false
var _hit := false


func _init(at: Array[Vector3], pairs: int) -> void:
	zone = at[0]
	can = at[1]
	hits.resize(pairs)
	dyed.resize(pairs)


## The cloud and the muralist, or nothing where a layout has none.
static func spots_of(layout: Layout) -> Array[Vector3]:
	var at: Array[Vector3] = []
	if layout.anchors.has(ZONE) and layout.anchors.has(CAN):
		at = [layout.anchors[ZONE], layout.anchors[CAN]]
	return at


## Seconds into her round.
func time() -> float:
	return (tick % ROUND) * SimClock.DT


func phase() -> Phase:
	var t := time()
	if t < LOOK_TIME:
		return Phase.LOOK
	return Phase.SHAKE if t < LOOK_TIME + SHAKE_TIME else Phase.SPRAY


## How far through the present phase she is, 0 to 1.
func share() -> float:
	var t := time()
	match phase():
		Phase.LOOK:
			return t / LOOK_TIME
		Phase.SHAKE:
			return (t - LOOK_TIME) / SHAKE_TIME
	return (t - LOOK_TIME - SHAKE_TIME) / SPRAY_TIME


## Which burst this is, from 0: its color, and how much of the wall is done.
func burst() -> int:
	@warning_ignore("integer_division")
	return tick / ROUND


## Seconds until the next burst starts; 0 during one.
func until_spray() -> float:
	return maxf(LOOK_TIME + SHAKE_TIME - time(), 0.0)


func gap(p: Vector3) -> float:
	return Vector2(p.x - zone.x, p.z - zone.z).length()


func step(world: SimWorld) -> void:
	var before := phase()
	tick += 1
	if phase() != Phase.SPRAY:
		if before == Phase.SPRAY:
			clean += 1 if _was_near and not _hit else 0
			_was_near = false
			_hit = false
		return
	for i in world.humans.size():
		var away := gap(world.humans[i].position)
		_was_near = _was_near or away < NEAR
		if away < RADIUS and not _hit:
			_faceful(world, i)
	for i in world.dogs.size():
		if gap(world.dogs[i].position) < RADIUS:
			dyed[i] = burst() % COLORS + 1


func write_state(out: StreamPeerBuffer) -> void:
	out.put_32(tick)
	out.put_32(clean)
	out.put_u8((1 if _was_near else 0) + (2 if _hit else 0))
	for k in hits:
		out.put_32(k)
	for k in dyed:
		out.put_32(k)


## They reel out of the cloud, the way they came.
func _faceful(world: SimWorld, i: int) -> void:
	_hit = true
	hits[i] += 1
	var h := world.humans[i]
	var back := -h.facing
	world.autopilots[i].stumble_to(h, h.position + Vector3(back.x, 0.0, back.z) * BACK_OFF)
