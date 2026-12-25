class_name WaveSim
extends RefCounted
## The big wave at Sitges (docs/specs/sitges.md), after PoLR 1's walk 39: the
## sea draws itself up behind the seawall, clears it and washes over the
## promenade, by the clock, whoever comes. A human in the wash is soaked and
## the phone takes a knock. The dog holds them back, hurries them through, or
## pulls them over to the dry side.

enum Phase { CALM, SWELL, WASH, DRAIN }

const WALL := "wave_wall"
const REACH := "wave_reach"
const CALM_TIME := 6.4  # s, the way is clear
const SWELL_TIME := 1.6  # s it heaps up and roars: the warning
const WASH_TIME := 1.3  # s
const DRAIN_TIME := 1.1  # s, running back: wet feet and no harm
const CYCLE := CALM_TIME + SWELL_TIME + WASH_TIME + DRAIN_TIME
const ROUND := int(CYCLE * SimClock.HZ + 0.5)  # ticks
const FULL := 0.45  # share of the wash by which it has run all the way up
const NEAR := 3.0  # m, a human this near its edge had to be kept out of it
const BACK_OFF := 2.6  # m they are washed inland
const DRIPS := 9.0  # s a wet dog drips

## The ground it washes over, x and z; the sea is to the south.
var ground := Rect2()
## Per pair: soakings, a crack each, and how long the dog still drips, s.
var hits := PackedInt32Array()
var dripping := PackedFloat32Array()
## Waves that broke with a human near and nobody in them.
var clean := 0
var tick := 0
var _was_near := false
var _hit := false


func _init(p_ground: Rect2, pairs: int) -> void:
	ground = p_ground
	hits.resize(pairs)
	dripping.resize(pairs)


## What the wave washes over, or nothing where a layout has none: from one
## end of the wall to the far corner of its reach.
static func ground_of(layout: Layout) -> Rect2:
	if not (layout.anchors.has(WALL) and layout.anchors.has(REACH)):
		return Rect2()
	var a := layout.anchors[WALL]
	var b := layout.anchors[REACH]
	return Rect2(a.x, a.z, b.x - a.x, b.z - a.z).abs()


## Seconds into its round.
func time() -> float:
	return (tick % ROUND) * SimClock.DT


func phase() -> Phase:
	var t := time()
	if t < CALM_TIME:
		return Phase.CALM
	if t < CALM_TIME + SWELL_TIME:
		return Phase.SWELL
	return Phase.WASH if t < CALM_TIME + SWELL_TIME + WASH_TIME else Phase.DRAIN


## How far through the present phase it is, 0 to 1.
func share() -> float:
	var t := time()
	match phase():
		Phase.CALM:
			return t / CALM_TIME
		Phase.SWELL:
			return (t - CALM_TIME) / SWELL_TIME
		Phase.WASH:
			return (t - CALM_TIME - SWELL_TIME) / WASH_TIME
	return (t - CALM_TIME - SWELL_TIME - WASH_TIME) / DRAIN_TIME


## How far up its ground the water stands, 0 at the wall to 1.
func reach() -> float:
	match phase():
		Phase.WASH:
			var f := minf(share() / FULL, 1.0)
			return 1.0 - (1.0 - f) * (1.0 - f)
		Phase.DRAIN:
			return 1.0 - share() * share()
	return 0.0


## Seconds until the next one is over the wall; 0 while it is.
func until_wash() -> float:
	return maxf(CALM_TIME + SWELL_TIME - time(), 0.0)


func in_water(p: Vector3) -> bool:
	return (
		p.x > ground.position.x
		and p.x < ground.end.x
		and p.z > ground.end.y - ground.size.y * reach()
		and p.z < ground.end.y
	)


## How far outside its ground `p` is, m; 0 on it.
func gap(p: Vector3) -> float:
	var x := maxf(maxf(ground.position.x - p.x, p.x - ground.end.x), 0.0)
	var z := maxf(maxf(ground.position.y - p.z, p.z - ground.end.y), 0.0)
	return sqrt(x * x + z * z)


func step(world: SimWorld) -> void:
	var before := phase()
	tick += 1
	var now := phase()
	for i in dripping.size():
		dripping[i] = maxf(dripping[i] - SimClock.DT, 0.0)
	if before == Phase.WASH and now == Phase.DRAIN:
		clean += 1 if _was_near and not _hit else 0
		_was_near = false
		_hit = false
	if now != Phase.WASH and now != Phase.DRAIN:
		return
	for i in world.dogs.size():
		if in_water(world.dogs[i].position):
			dripping[i] = DRIPS
	if now != Phase.WASH:
		return
	for i in world.humans.size():
		_was_near = _was_near or gap(world.humans[i].position) < NEAR
		if in_water(world.humans[i].position) and not _hit:
			_soaked(world, i)


func write_state(out: StreamPeerBuffer) -> void:
	out.put_32(tick)
	out.put_32(clean)
	out.put_u8((1 if _was_near else 0) + (2 if _hit else 0))
	for k in hits:
		out.put_32(k)
	for s in dripping:
		out.put_double(s)


## Washed off their feet, inland.
func _soaked(world: SimWorld, i: int) -> void:
	_hit = true
	hits[i] += 1
	var h := world.humans[i]
	world.autopilots[i].stumble_to(h, h.position + Vector3.FORWARD * BACK_OFF)
