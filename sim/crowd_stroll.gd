class_name CrowdStroll
extends RefCounted
## Those of the crowd who go round a loop (docs/specs/people.md, Going round): alone, or
## in company (CrowdParty) that stops in the middle of the street to talk. They make way
## for your human and your dog. What they are drawn and bumped as is CrowdSim's.

const PACES := Vector2(0.95, 1.35)  # m/s, of who is alone
const EVERY := 18.0  # m of a loop to each of them
const PARTY_EVERY := 15.0  # m of a loop to each party
const TOGETHER := 3  # one in so many has company
const CATCHES_UP := 1.7  # times their pace
const STRAGGLES := 1.2  # m from their place, and who leads waits
const SEES := Vector2(0.9, 2.6)  # m behind and ahead, in which somebody is made way for
const ASIDE := 1.25  # m/s
const WEDGED := 0.25  # m something in the way turns them, and they go straight on
const MID_STEP := 2  # ticks to a step, where nobody is near
const FAR_STEP := 4  # and where nobody looks

var starts := PackedInt32Array()  # of each party, who leads it
var who := PackedInt32Array()
var lead := PackedInt32Array()  # whose company, as a place in `who`, or -1
var place := PackedInt32Array()  # of them
var many := PackedInt32Array()  # in their party
var slot := PackedVector2Array()  # m to the right of who leads, and behind
var tour := PackedByteArray()
var loops: Array[PackedVector3Array] = []
var seg := PackedInt32Array()
var line := PackedVector3Array()  # where on the loop who leads has got to
var way := PackedVector3Array()
var pace := PackedFloat64Array()
var talks := PackedVector2Array()  # s walking, and s standing
var since := PackedFloat64Array()
var aside := PackedFloat64Array()


## People all along a loop, some of them two by two; the first has beer to sell if `beer`.
func fill(c: CrowdSim, route: Array[Vector3], beer: bool, day := {}) -> void:
	var loop := PackedVector3Array(route)
	var span := RiderSim.long(loop)
	var count := StreetDay.heads(maxi(1, roundi(span / EVERY)), day)
	for k in count:
		var n := c.size()
		var share := fposmod(n * 0.618, 1.0)
		var role := CrowdParty.Role.HAWKER if beer and k == 0 else CrowdParty.Role.LOCAL
		var us: Array[Vector3] = [Vector3(0, 0, role)]
		if n % TOGETHER == 0 and role == CrowdParty.Role.LOCAL:
			us.append(Vector3(-CrowdParty.ABREAST, 0, role))  # on the inside
		var long_walk := Vector3(lerpf(PACES.x, PACES.y, share), 1000.0, 0.0)
		_join(c, loop, span * (k + share * 0.8) / count, us, long_walk, false)


## Parties all along a loop as wide as the street.
func fill_wide(c: CrowdSim, route: Array[Vector3], sights: bool, day := {}) -> void:
	var loop := PackedVector3Array(route)
	var span := RiderSim.long(loop)
	var count := StreetDay.heads(maxi(1, roundi(span / PARTY_EVERY)), day)
	for k in count:
		var n := c.size()
		var what := CrowdParty.pick(sights, n + k)
		var us := CrowdParty.make(what, n)
		_join(c, loop, span * (k + 0.3) / count, us, CrowdParty.WAYS[what], what == "tour")


func _join(
	c: CrowdSim,
	loop: PackedVector3Array,
	along: float,
	us: Array[Vector3],
	how: Vector3,
	is_tour: bool
) -> void:
	var at := 0
	while along > loop[at].distance_to(loop[(at + 1) % loop.size()]):
		along -= loop[at].distance_to(loop[(at + 1) % loop.size()])
		at = (at + 1) % loop.size()
	var on := (loop[(at + 1) % loop.size()] - loop[at]).normalized()
	var first := who.size()
	starts.append(first)
	for k in us.size():
		var off := Vector2(us[k].x, us[k].y)
		who.append(c.size())
		lead.append(-1 if k == 0 else first)
		place.append(k)
		many.append(us.size())
		slot.append(off)
		tour.append(1 if is_tour else 0)
		loops.append(loop if k == 0 else PackedVector3Array())
		seg.append(at)
		line.append(loop[at] + on * along)
		way.append(on)
		pace.append(how.x)
		talks.append(Vector2(how.y, how.z))
		since.append(fposmod(first * 7.3, how.y + how.z))
		aside.append(0.0)
		c.stroller(line[-1] + _off(on, off), on, roundi(us[k].z))


static func _off(on: Vector3, off: Vector2) -> Vector3:
	return Vector3(-on.z, 0.0, on.x) * off.x - on * off.y


func step(world: SimWorld, c: CrowdSim, dt: float, tick: int) -> void:
	for first in starts:
		var every := 1
		match c.reach[who[first]]:
			CrowdSim.FAR:
				every = FAR_STEP
			CrowdSim.MID:
				every = MID_STEP
		if (tick + first) % every == 0:
			_step_party(world, c, first, dt * every)


func _step_party(world: SimWorld, c: CrowdSim, first: int, span: float) -> void:
	for k in range(first, first + many[first]):
		var i := who[k]
		if not c.minds.own(i) or c.leash.reeling(i):
			continue
		if first == k:
			_walk_on(c, k, span)
		var standing := since[first] > talks[first].x
		var to := line[first]
		var look := way[first]
		if not standing:
			to += _off(look, slot[k])
		elif tour[k] == 1:
			to += _off(look, slot[k])
			look = -look if k == first else look
		elif many[k] > 1:
			to = CrowdParty.ring(to, look, place[k], many[k])
			look = line[first] + look * CrowdParty.ring_size(many[k]) - to
			look = look.normalized()
		if c.reach[i] == CrowdSim.NEAR and world != null:
			_make_way(world, c, k, way[first], span)
		if aside[k] != 0.0:
			var by := to + _off(way[first], Vector2(aside[k], 0.0))
			var clear := Collide.push_out_near(
				world.solid_grid, by, CrowdSim.HUMAN_RADIUS, CrowdSim.HUMAN_HEIGHT
			)
			to = clear if clear.distance_to(by) < WEDGED else to
		_go(c, i, to, look, pace[first] * CATCHES_UP * c.leash.slowed(i) * span)


## Who leads goes on along the loop, or stands while they talk.
func _walk_on(c: CrowdSim, k: int, dt: float) -> void:
	since[k] += dt
	if since[k] > talks[k].x:
		if since[k] > talks[k].x + talks[k].y:
			since[k] = 0.0
		return
	if c.pos[who[k]].distance_to(line[k]) > STRAGGLES:
		return
	var loop := loops[k]
	var next := loop[(seg[k] + 1) % loop.size()]
	var to := Vector3(next.x - line[k].x, 0.0, next.z - line[k].z)
	var far := to.length()
	var by := pace[k] * dt
	if far <= by:
		line[k] = next
		seg[k] = (seg[k] + 1) % loop.size()
		return
	way[k] = to / far
	line[k] += way[k] * by


static func _go(c: CrowdSim, i: int, to: Vector3, look: Vector3, by: float) -> void:
	var off := Vector3(to.x - c.pos[i].x, 0.0, to.z - c.pos[i].z)
	var far := off.length()
	if far > 0.6:
		look = off / far  # they have to catch up
	c.pos[i] = to if far <= by else c.pos[i] + off * (by / far)
	if look.length_squared() > 0.5:
		c.facing[i] = look


## A step to the side for whoever comes, and back into line once they are past.
func _make_way(world: SimWorld, c: CrowdSim, k: int, on: Vector3, dt: float) -> void:
	var at := c.pos[who[k]]
	var want := 0.0
	for h in world.humans:
		want = _past(at, on, aside[k], h.position, HumanSim.RADIUS, want)
	for d in world.dogs:
		want = _past(at, on, aside[k], d.position, DogSim.RADIUS, want)
	aside[k] = move_toward(aside[k], want, ASIDE * dt)


static func _past(at: Vector3, on: Vector3, now: float, p: Vector3, r: float, want: float) -> float:
	var to := p - at
	var along := to.x * on.x + to.z * on.z
	var clear := r + CrowdSim.HUMAN_RADIUS + 0.12
	if along < -SEES.x or along > SEES.y or absf(to.y) > CrowdMinds.LEVEL:
		return want
	var across := -to.x * on.z + to.z * on.x + now  # m to the right of their own line
	if absf(across) >= clear:
		return want
	return across - clear if across > 0.0 else across + clear


func write_state(out: StreamPeerBuffer) -> void:
	for k in who.size():
		out.put_float(aside[k])
		if lead[k] < 0:
			out.put_32(seg[k])
			out.put_double(since[k])
			out.put_double(line[k].x)
			out.put_double(line[k].z)
