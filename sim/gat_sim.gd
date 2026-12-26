class_name GatSim
extends BossSim
## El Gat, the bronze cat of the Rambla del Raval, off his plinth
## (docs/specs/bosses.md): a paw in front of him, a tail behind, and the
## pounce. `pos` is his middle; he is long, so he meets the world as three
## circles down his length.

enum State {
	WAKE,
	PROWL,
	SWAT,
	SORE,
	BACK,
	WARN,
	SWEEP,
	CROUCH,
	LEAP,
	DOWN,
	REST,
	HOME,
	SULK,
	ROUND,
	NOSE,
	SETTLED
}

const ANCHOR := "gat_home"
const STATUE := "big_cat"
const HEIGHT := 1.9  # m, his back
const BODY := 0.95  # m
const ALONG: Array[float] = [1.1, 0.0, -1.3]  # m from his middle, the circles
const PAWS := 1.4  # m ahead of his middle
const RUMP := 1.7  # m behind it, where the tail begins
const WAKE_TIME := 2.0  # s
const PROWL_TIME := 1.9  # s between attacks
const PROWL_SPEED := 2.2  # m/s
const PROWL_NEAR := 4.2  # m from his middle to whom he is after
const PROWL_FAR := 6.0  # m, the same once he pounces
const TURN := 2.4  # rad/s
const TURN_FAST := 5.0
const SWAT_TIME := 0.9  # s the ring fills
const SWAT_R := 1.0  # m
const PAW := 2.7  # m from his middle a paw comes down
const LUNGE := 5.0  # m/s, getting there
const SORE_TIME := 1.8  # s he looks at his paw
const HEAD := 2.0  # m ahead of his middle, his head while it is low
const BOOP := 1.4  # m
const BACK_TIME := 1.6  # s at most, turning his back
const WARN_TIME := 0.9  # s
const SWEEP_TIME := 0.6  # s
const TAIL_R := 2.5  # m
const CATCH_R := 2.7  # m, how far out a tight leash still catches it
const CROUCH_TIME := 1.35  # s
const LOCK := 0.8  # s before he leaps, the ring stops following
const MARK_SPEED := 9.0  # m/s, the ring's
const LEAP_TIME := 0.5  # s
const LEAP_UP := 1.7  # m
const LEAP_NEAR := 2.6  # m he leaps at least, and at most
const LEAP_FAR := 9.0
const POUNCE_R := 1.2  # m
const TAUT := 0.97  # of the reel
const TANGLE := 0.8  # m from the ring's middle
const CRASH := 0.75  # m from the ring's middle to what he comes down on
const CRASH_TALL := 0.4  # m, lower than this he lands on it like a cat
const KNOCK := 1.4  # m
const DOWN_TIME := 1.8  # s
const REST_TIME := 0.8  # s
const HOME_SPEED := 3.2  # m/s
const HOP := 4.5  # m at most, over what stands in his way home
const POST := 3.8  # m behind his middle, the tail's end on the ground
const POST_R := 0.2  # m
const POST_TALL := 1.2  # m
const TIE := 0.8  # turns round the tail
const LOOKS := 4.6  # m from the tail, your human stops to film
const ROUND_TIME := 1.1  # s
const NOSE_TIME := 3.5  # s
const NOSE := 2.7  # m ahead of his middle
const NOSE_BOOP := 1.0  # m
## Where a ring may be, from his plinth: the walk and the palms beside it.
const YARD := Rect2(-12.5, -10.0, 21.0, 30.0)

var state: State = State.WAKE
var yaw := 0.0
## The ring of a swat or a pounce, and the tail's root for a sweep.
var mark := Vector3.ZERO
## How far off the ground he is.
var lift := 0.0
## For the goals and the tests.
var boops := 0
var tugs := 0
var tangles := 0
var crashes := 0
var tied := false
## Back on his plinth, and a statue again.
var bronze := false

var _home := Vector3.ZERO
var _attack := 0
var _hit := 0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _seen := false
## He has walked onto a leash: it lies through him.
var _astride := false
var _near := PackedInt32Array()


func _init(layout: Layout, pairs: int) -> void:
	_home = layout.anchor(ANCHOR)
	pos = _home
	mark = _home
	_look(0.0)
	timer = WAKE_TIME
	hits.resize(pairs)


## The statue is him: while he is about, nothing stands on the plinth.
func place(world: SimWorld) -> void:
	_stand_statue(world, false)


func leave(world: SimWorld) -> void:
	super(world)
	_stand_statue(world, true)


func settled() -> bool:
	return state == State.SETTLED


func filmed() -> bool:
	return _seen and state in [State.SULK, State.ROUND, State.NOSE]


func warning() -> float:
	match state:
		State.SWAT:
			return 1.0 - timer / SWAT_TIME
		State.WARN:
			return 1.0 - timer / WARN_TIME
		State.CROUCH:
			return 1.0 - timer / CROUCH_TIME
	return 0.0


## Whether the pounce's ring has stopped following.
func locked() -> bool:
	return state == State.LEAP or (state == State.CROUCH and timer <= LOCK)


func step(world: SimWorld, dt: float) -> void:
	timer = maxf(0.0, timer - dt)
	if state != State.SETTLED:
		_pace(world)
	match state:
		State.WAKE, State.DOWN, State.REST:
			if timer <= 0.0:
				_prowl()
		State.PROWL:
			_step_prowl(world, dt)
		State.SWAT:
			_step_swat(world, dt)
		State.SORE:
			_step_sore(world)
		State.BACK:
			_step_back(world, dt)
		State.WARN:
			if timer <= 0.0:
				_hit = 0
				_go(State.SWEEP, SWEEP_TIME)
		State.SWEEP:
			_step_sweep(world)
		State.CROUCH:
			_step_crouch(world, dt)
		State.LEAP:
			_step_leap(world)
		State.HOME:
			_step_home(world, dt)
		State.SULK, State.ROUND, State.NOSE:
			_step_sulk(world, dt)
		State.SETTLED:
			if not bronze and _turn(0.0, TURN_FAST, dt) < 0.02:
				bronze = true
				_stand_statue(world, true)
	if not in_air() and not bronze:
		_keep_off(world)
	_astride = part() == 3 and not bronze and _on_a_leash(world)


## His middle, his ends, for the leash: it lies against him. One he has walked
## onto on his way home is let go until it is clear, or he would sit there with
## half on either side of him, and the dog held fast.
func append_bodies(out: Array[Vector4]) -> void:
	if in_air() or _astride or settled():
		return
	for a in ALONG:
		var p := pos + facing * a
		out.append(Vector4(p.x, p.y + HEIGHT, p.z, BODY))


func in_air() -> bool:
	return state == State.LEAP or lift > 0.0


func nose() -> Vector3:
	return pos + facing * NOSE


## The end of his tail, where the leash goes round it.
func tail() -> Vector3:
	return pos - facing * POST


func for_camera() -> Array[Vector4]:
	if settled():
		return []
	var soon := maxf(timer, 0.3) if warning() > 0.0 else 1.2
	if state in [State.SWAT, State.CROUCH, State.LEAP]:
		var mid := (pos + mark) * 0.5
		return [Vector4(mid.x, mid.y + 1.0, mid.z, soon)]
	return [Vector4(pos.x, pos.y + 1.0, pos.z, soon)]


func write_state(out: StreamPeerBuffer) -> void:
	super(out)
	out.put_u8(state)
	for p: Vector3 in [mark, _from, _to]:
		out.put_double(p.x)
		out.put_double(p.y)
		out.put_double(p.z)
	out.put_double(yaw)
	out.put_double(lift)
	for n: int in [
		boops,
		tugs,
		tangles,
		crashes,
		int(tied),
		int(bronze),
		int(_seen),
		int(_astride),
		_attack,
		_hit
	]:
		out.put_32(n)


func _go(s: State, time: float) -> void:
	state = s
	timer = time


func _prowl() -> void:
	if part() == 3:
		_go(State.HOME, 0.0)
	else:
		_go(State.PROWL, PROWL_TIME)


## Squares up to them, and then does the next thing he does.
func _step_prowl(world: SimWorld, dt: float) -> void:
	var h := world.humans[prey].position
	_turn(_bearing(h), TURN, dt)
	var want := PROWL_NEAR if part() == 1 else PROWL_FAR
	var gap := _flat(h, pos) - want
	if absf(gap) > 0.2:
		_walk(world, facing * (signf(gap) * PROWL_SPEED * dt))
	if timer > 0.0:
		return
	prey = _attack % world.humans.size()
	var turn := _attack % 3
	_attack += 1
	if part() == 2 and turn != 1:
		mark = _yard(world.dogs[prey].position)
		_go(State.CROUCH, CROUCH_TIME)
	elif turn == 2:
		_go(State.BACK, BACK_TIME)
	else:
		mark = _yard(world.dogs[prey].position)
		_go(State.SWAT, SWAT_TIME)


## He gets the ring within reach of a paw, and the paw comes down.
func _step_swat(world: SimWorld, dt: float) -> void:
	_turn(_bearing(mark), TURN_FAST, dt)
	var gap := _flat(mark, pos) - PAW
	var most := LUNGE * dt
	_walk(world, facing * clampf(gap, -most, most))
	if timer > 0.0:
		return
	if _strike(world, SWAT_R):
		_go(State.REST, REST_TIME)
	else:
		_go(State.SORE, SORE_TIME)


func _step_sore(world: SimWorld) -> void:
	for d in world.dogs:
		if _flat(d.position, pos + facing * HEAD) < BOOP:
			boops += 1
			_worn(1)
			return
	if timer <= 0.0:
		_prowl()


## A cat who turns his back has not finished with you.
func _step_back(world: SimWorld, dt: float) -> void:
	var h := world.humans[prey].position
	var left := _turn(_bearing(h) + PI, TURN, dt)
	var gap := _flat(h, pos) - PROWL_NEAR
	if absf(gap) > 0.2:
		_walk(world, facing * (-signf(gap) * PROWL_SPEED * dt))
	if left > 0.05 and timer > 0.0:
		return
	mark = pos - facing * RUMP
	_go(State.WARN, WARN_TIME)


func _step_sweep(world: SimWorld) -> void:
	if _leash_in(world, _in_fan):
		tugs += 1
		_worn(1)
		return
	for i in world.humans.size():
		var h := world.humans[i]
		if _hit & (1 << (2 * i)) == 0 and _in_fan(h.position, TAIL_R):
			_hit |= 1 << (2 * i)
			hits[i] += 1
			world.autopilots[i].stumble_to(h, h.position * 2.0 - mark)
		var d := world.dogs[i]
		if _hit & (2 << (2 * i)) == 0 and _in_fan(d.position, TAIL_R):
			_hit |= 2 << (2 * i)
			_knock(d, mark, KNOCK, world.solid_grid)
	if timer <= 0.0:
		_go(State.REST, REST_TIME)


## Behind him, within `r` of where his tail begins.
func _in_fan(p: Vector3, r: float) -> bool:
	return _flat(p, mark) < r and (p - mark).dot(facing) < 0.0


## Down on his elbows, the back end going: the ring runs after her,
## until he has made up his mind.
func _step_crouch(world: SimWorld, dt: float) -> void:
	if not locked():
		mark = mark.move_toward(_yard(world.dogs[prey].position), MARK_SPEED * dt)
	_turn(_bearing(mark), TURN_FAST, dt)
	if timer > 0.0:
		return
	var way := _way(mark)
	mark = pos + way * clampf(_flat(mark, pos), LEAP_NEAR, LEAP_FAR)
	_look(SimMath.atan2(way.z, way.x))
	_from = pos
	_to = mark - way * PAWS
	_go(State.LEAP, LEAP_TIME)


func _step_leap(world: SimWorld) -> void:
	_fly(world)
	if timer > 0.0:
		return
	if _on_something(world):
		crashes += 1
		_worn(2)
	elif _strike(world, POUNCE_R):
		_go(State.REST, REST_TIME)
	elif _leash_in(world, _in_ring):
		tangles += 1
		_worn(2)
	else:
		_go(State.REST, REST_TIME)


## From `_from` to `_to` by the time the timer is out, and down.
func _fly(world: SimWorld) -> void:
	var u := 1.0 - maxf(0.0, timer) / LEAP_TIME
	pos = _from.lerp(_to, u)
	lift = 4.0 * LEAP_UP * u * (1.0 - u)
	if timer <= 0.0:
		lift = 0.0
		_walk(world, Vector3.ZERO)


func _in_ring(p: Vector3, _r: float) -> bool:
	return _flat(p, mark) < TANGLE


## Whether the ring is on a palm, a bench or anything else no cat lands on.
func _on_something(world: SimWorld) -> bool:
	var g := world.solid_grid
	g.near(mark.x, mark.z, CRASH, 0.0, _near)
	for i in _near:
		if g.blocker[i] == 0 or g.top[i] < mark.y + CRASH_TALL or g.bottom[i] > mark.y + HEIGHT:
			continue
		if Collide.gap(g.solids[i], mark) < CRASH:
			return true
	return false


## Whoever is in the ring pays for it, and so does a human on the other end
## of a tight leash. Whether anybody was in it.
func _strike(world: SimWorld, r: float) -> bool:
	var hit := false
	for i in world.humans.size():
		var h := world.humans[i]
		var d := world.dogs[i]
		var on_dog := _flat(d.position, mark) < r
		var yanked := on_dog and world.ropes[i].stretch >= TAUT
		if _flat(h.position, mark) < r or yanked:
			hits[i] += 1
			world.autopilots[i].stumble_to(h, d.position if yanked else h.position + facing * 4.0)
			hit = true
		if on_dog:
			_knock(d, mark, KNOCK, world.solid_grid)
			hit = true
	return hit


## A tight leash with some of it where `inside` says.
static func _leash_in(world: SimWorld, inside: Callable) -> bool:
	for rope in world.ropes:
		if rope.stretch < TAUT:
			continue
		for p in rope.points:
			if inside.call(p, CATCH_R):
				return true
	return false


## He is down, and worn by it where `in_part` is what this part asks.
func _worn(in_part: int) -> void:
	if part() == in_part:
		wear += 1
	_go(State.DOWN, DOWN_TIME)


## Back to his plinth, where he sits down with his back to everybody. A palm
## in his way he jumps, or he would push at it for good.
func _step_home(world: SimWorld, dt: float) -> void:
	if lift > 0.0:
		_fly(world)
		return
	var gap := _flat(_home, pos)
	var most := HOME_SPEED * dt
	if gap > most:
		var left := _turn(_bearing(_home), TURN_FAST, dt)
		_walk(world, _way(_home) * most)
		if left < 0.05 and gap - _flat(_home, pos) < most * 0.25:
			_from = pos
			_to = pos + _way(_home) * minf(HOP, _flat(_home, pos))
			timer = LEAP_TIME - dt
			_fly(world)
		return
	pos = _home
	if _turn(0.0, TURN, dt) < 0.02:
		_look(0.0)
		_sulk(world)


func _sulk(world: SimWorld) -> void:
	tied = false
	_leg = world.rope_obstacles.add_post(tail(), POST_R, POST_TALL)
	_go(State.SULK, 0.0)


## Somebody has hold of his tail: he comes round to see who.
func _step_sulk(world: SimWorld, dt: float) -> void:
	match state:
		State.SULK:
			_seen = _seen or _flat(world.humans[prey].position, tail()) < LOOKS
			for rope in world.ropes:
				if absf(MissionSim.turns_round(rope, tail())) >= TIE:
					tied = true
			if tied:
				super.leave(world)
				_go(State.ROUND, ROUND_TIME)
		State.ROUND:
			_turn(PI, PI / ROUND_TIME, dt)
			if timer <= 0.0:
				_look(PI)
				_go(State.NOSE, NOSE_TIME)
		State.NOSE:
			for d in world.dogs:
				if _flat(d.position, nose()) < NOSE_BOOP:
					_go(State.SETTLED, 0.0)
					for h in world.humans:  # no more rounds: home
						h.next = maxi(h.next, h.route.size() - 2)
					return
			if timer <= 0.0 and _turn(0.0, TURN_FAST, dt) < 0.02:
				_look(0.0)
				_sulk(world)


## Nobody stands inside him.
func _keep_off(world: SimWorld) -> void:
	for a in ALONG:
		var c := pos + facing * a
		for d in world.dogs:
			d.position = _beside(d.position, c, BODY + d.radius)
			d.collide(world.solid_grid)
		for h in world.humans:
			var at := _beside(h.position, c, BODY + HumanSim.RADIUS)
			if at != h.position:
				h.position = at
				h.collide(world.solid_grid)


static func _beside(p: Vector3, c: Vector3, r: float) -> Vector3:
	var gap := _flat(p, c)
	if gap >= r:
		return p
	var out := Vector3(p.x - c.x, 0.0, p.z - c.z) / gap if gap > 0.01 else Vector3.BACK
	return Vector3(c.x + out.x * r, p.y, c.z + out.z * r)


func _on_a_leash(world: SimWorld) -> bool:
	var ends: Array[Vector3] = [pos + facing * ALONG[0], pos + facing * ALONG[-1]]
	var a := Vector2(ends[0].x, ends[0].z)
	var b := Vector2(ends[1].x, ends[1].z)
	for rope in world.ropes:
		for i in rope.points.size() - 1:
			var p := rope.points[i]
			var q := rope.points[i + 1]
			if minf(p.y, q.y) >= pos.y + HEIGHT:
				continue
			var from := Vector2(p.x, p.z)
			if Geometry2D.segment_intersects_segment(from, Vector2(q.x, q.z), a, b) != null:
				return true
	return false


## Moves him, all of him out of whatever is solid.
func _walk(world: SimWorld, by: Vector3) -> void:
	pos += by
	for a in ALONG:
		var c := pos + facing * a
		var to := Collide.push_out_near(world.solid_grid, c, BODY, HEIGHT)
		pos.x += to.x - c.x
		pos.z += to.z - c.z


func _look(angle: float) -> void:
	facing = Vector3(SimMath.cos(angle), 0.0, SimMath.sin(angle))
	yaw = SimMath.atan2(facing.z, facing.x)


## Comes round towards `angle`; how far there still is to go.
func _turn(angle: float, rate: float, dt: float) -> float:
	var off := SimMath.angle(Vector2(SimMath.cos(angle - yaw), SimMath.sin(angle - yaw)))
	var most := rate * dt
	_look(yaw + clampf(off, -most, most))
	return maxf(0.0, absf(off) - most)


func _bearing(at: Vector3) -> float:
	return SimMath.atan2(at.z - pos.z, at.x - pos.x)


func _way(at: Vector3) -> Vector3:
	var to := Vector3(at.x - pos.x, 0.0, at.z - pos.z)
	return to.normalized() if to.length() > 0.01 else facing


func _yard(p: Vector3) -> Vector3:
	return Vector3(
		clampf(p.x, _home.x + YARD.position.x, _home.x + YARD.end.x),
		_home.y,
		clampf(p.z, _home.z + YARD.position.y, _home.z + YARD.end.y)
	)


## Takes the statue off its plinth for bodies and for the leash, or puts it
## back: its solid is the sim's own copy (PilonaSim.own).
func _stand_statue(world: SimWorld, up: bool) -> void:
	for i in world.solids.size():
		var s := world.solids[i]
		if s.kind.id != STATUE:
			continue
		s.center.y = _home.y + s.half.y * (1.0 if up else -1.1)
		world.solid_grid.top[i] = s.top()
		world.solid_grid.bottom[i] = s.bottom()
		var k := world.rope_obstacles.center.find(Vector2(s.center.x, s.center.z))
		world.rope_obstacles.top[k] = s.top()
		world.rope_obstacles.bottom[k] = s.bottom()
