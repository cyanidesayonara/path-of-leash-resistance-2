class_name DracSim
extends WalkingBossSim
## El Drac, the mosaic salamander of Park Güell's stairs, up in the hall of
## columns (docs/specs/bosses.md): he spits, he lies across your human's way
## and says he is a statue, and he runs after a dog nose down. `pos` is his
## shoulders; all the rest of him goes exactly where they have been.

enum State {
	WAKE,
	PROWL,
	AIM,
	SPRAY,
	WET,
	CROSS,
	LIE,
	SCENT,
	CHASE,
	KNOT,
	DOWN,
	REST,
	HOME,
	CLIMB,
	HUG,
	SLIP,
	NOSE,
	SETTLED
}

const ANCHOR := "drac_home"
const COLUMN := "drac_column"
const JOINTS := 14
const GAP := 0.4  # m between them: shoulders to the end of his tail
const TORSO := 6  # joints of him anybody bumps into; the rest is tail
const BODY := 0.42  # m
const HEIGHT := 0.8  # m
const HEAD := 0.6  # m ahead of his shoulders
const NOSE := 1.05  # m
const WAKE_TIME := 2.0  # s
const PROWL_TIME := 1.8  # s between attacks
const PROWL_SPEED := 3.0  # m/s
const PROWL_R := 5.4  # m round your human, and he cuts the corner
const LEAD := 0.7  # rad ahead of himself that he heads for
const TURN := 3.2  # rad/s
const TURN_FAST := 6.0
const AIM_TIME := 1.0  # s
const LOCK := 0.35  # s before he spits, he stops following
const AIM_SPEED := 0.9  # m/s, coming round
const SPRAY_TIME := 0.6  # s
const LANE := 8.5  # m
const LANE_HALF := 0.42  # m
const COVER := 0.1  # m either side of a column that still covers
const SPLASH := 7.0  # m, from closer than this it comes back at him
const PUSH := 6.5  # m/s, a dog in the water
const WET_TIME := 2.4  # s
const BOOP := 1.0  # m
const CROSS_TIME := 5.5  # s at most
const CROSS_SPEED := 4.4  # m/s
const LIE_JOINT := 5  # what he puts across the way
const LIE_NEAR := 2.4  # m
const LIE_FAR := 5.0
const LIE_AHEAD := 0.95  # cosine
const LIE_TIME := 5.0  # s
const TRIP := 0.62  # m
const SCENT_TIME := 1.0  # s
const SCENT_STEP := 0.25  # m between her prints
const SCENTS := 26  # prints he starts with
const CHASE_TIME := 8.0  # s
const CHASE_SPEED := 4.8  # m/s
const CHASE_FROM := 2.6  # m/s, and up to that in this long
const CHASE_UP := 1.2  # s
const CATCH := 0.75  # m from his nose
const KNOT := 0.8  # turns of him round one column
const KNOT_NEAR := 1.7  # m from it
const KNOT_TIME := 2.6  # s
const DOWN_TIME := 1.8  # s
const REST_TIME := 0.8  # s
const KNOCK := 1.4  # m
const START := Vector3(4.0, 0.0, 5.0)  # m from his column, where he is waiting
const HOME_SPEED := 4.6  # m/s
const CLIMB_SPEED := 4.2  # m/s
const PILE := 0.3  # of his height up there, once he is down
const TIE := 0.8  # turns of the leash round his column
const LOOKS := 4.0  # m from it, your human stops to film
const SLIP_TIME := 0.8  # s
const NOSE_TIME := 4.0  # s
const NOSE_BOOP := 1.1  # m
const LEAVE_SPEED := 6.0  # m/s
## Where he goes, from his column: the hall's first rows and the court.
const YARD := Rect2(-21.0, -8.6, 43.0, 15.2)

var state: State = State.WAKE
var body: LongBody
## His joints, shoulders first, where they are to be seen.
var spine := PackedVector3Array()
## How far the water goes this time, and whether a column is why.
var reach := LANE
var covered := false
## Where she has been, oldest first: what he follows.
var scent := PackedVector3Array()
## 1 once he has slid down his column.
var slid := 0.0
var tied := false
## Back on his plinth, and a fountain again.
var bronze := false
## For the goals and the tests.
var boops := 0
var knots := 0
var trips := 0
var splashes := 0

var _home := Vector3.ZERO
var _column := Vector3.ZERO
var _path := PackedVector3Array()
var _spin := 1.0
var _attack := 0
var _hit := 0
var _seen := false
var _near := PackedInt32Array()


func _init(layout: Layout, pairs: int) -> void:
	_home = layout.anchor(ANCHOR)
	_column = layout.anchor(COLUMN)
	pos = _column + START
	_look(PI)
	body = LongBody.new(JOINTS, GAP, pos, Vector3.RIGHT)
	_follow()
	timer = WAKE_TIME
	hits.resize(pairs)


func settled() -> bool:
	return state == State.SETTLED


## A dragon after a dog is worth looking up for, too.
func filmed() -> bool:
	if state in [State.SCENT, State.CHASE, State.KNOT]:
		return true
	return _seen and state in [State.HUG, State.SLIP, State.NOSE]


func warning() -> float:
	match state:
		State.AIM:
			return 1.0 - timer / AIM_TIME
		State.SCENT:
			return 1.0 - timer / SCENT_TIME
	return 0.0


## Where the water comes out.
func mouth() -> Vector3:
	return pos + facing * HEAD


func nose() -> Vector3:
	return pos + facing * NOSE


func column() -> Vector3:
	return _column


func on_ground() -> bool:
	return not state in [State.CLIMB, State.HUG, State.SLIP, State.NOSE, State.SETTLED]


func step(world: SimWorld, dt: float) -> void:
	timer = maxf(0.0, timer - dt)
	if state != State.SETTLED:
		_pace(world)
	if part() == 2:
		_sniff(world)
	match state:
		State.WAKE, State.DOWN, State.REST, State.KNOT:
			if timer <= 0.0:
				_prowl()
		State.PROWL:
			_circle(world, PROWL_SPEED, dt)
			if timer <= 0.0:
				_next(world)
		State.AIM:
			_step_aim(world, dt)
		State.SPRAY:
			_step_spray(world, dt)
		State.WET:
			_step_wet(world)
		State.CROSS:
			_step_cross(world, dt)
		State.LIE:
			_step_lie(world)
		State.SCENT:
			_step_scent(world, dt)
		State.CHASE:
			_step_chase(world, dt)
		_:
			_step_end(world, dt)
	_follow()
	if on_ground():
		_keep_off(world)


func for_camera() -> Array[Vector4]:
	if settled():
		return []
	var at := (pos + spine[TORSO]) * 0.5
	if state in [State.CLIMB, State.HUG, State.SLIP, State.NOSE]:
		at = _column
	elif state in [State.AIM, State.SPRAY]:
		at = pos + facing * minf(reach, 3.0)
	var soon := maxf(timer, 0.3) if warning() > 0.0 else 1.2
	return [Vector4(at.x, _column.y + 0.8, at.z, soon)]


func write_state(out: StreamPeerBuffer) -> void:
	super(out)
	out.put_u8(state)
	body.write_state(out)
	for list: PackedVector3Array in [scent, _path]:
		out.put_32(list.size())
		for p in list:
			out.put_double(p.x)
			out.put_double(p.y)
			out.put_double(p.z)
	for f: float in [yaw, reach, slid, _spin]:
		out.put_double(f)
	for n: int in [
		boops,
		knots,
		trips,
		splashes,
		int(tied),
		int(bronze),
		int(covered),
		int(_seen),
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


## The next thing he does.
func _next(world: SimWorld) -> void:
	prey = _attack % world.humans.size()
	var turn := _attack % 3
	_attack += 1
	_hit = 0
	if part() == 2 and turn != 1:
		_go(State.SCENT, SCENT_TIME)
	elif turn == 1:
		var h := world.humans[prey]
		var ahead := _heading(h).cross(pos - h.position).y
		_spin = 1.0 if ahead > 0.0 else -1.0  # the short way round to the front
		_go(State.CROSS, CROSS_TIME)
	else:
		_go(State.AIM, AIM_TIME)


## Round your human, close along the ground, and never straight at them.
func _circle(world: SimWorld, speed: float, dt: float) -> void:
	var h := world.humans[prey].position
	var from := SimMath.atan2(pos.z - h.z, pos.x - h.x) + LEAD * _spin
	var at := h + Vector3(SimMath.cos(from), 0.0, SimMath.sin(from)) * PROWL_R
	var kept := _yard(at)
	if state == State.PROWL and _flat(kept, at) > PROWL_R * 0.5:
		_spin = -_spin
	_run(world, kept, speed, TURN, dt)


## Comes round to her as he draws breath. What stands in the water's way is
## there to see: the lane stops at it.
func _step_aim(world: SimWorld, dt: float) -> void:
	if timer > LOCK:
		_run(world, world.dogs[prey].position, AIM_SPEED, TURN_FAST, dt)
	_measure(world)
	if timer <= 0.0:
		_go(State.SPRAY, SPRAY_TIME)


func _step_spray(world: SimWorld, dt: float) -> void:
	for i in world.humans.size():
		var h := world.humans[i]
		var d := world.dogs[i]
		var wet := _in_lane(d.position, d.radius)
		if wet:
			d.position += facing * (PUSH * dt)
			d.collide(world.solid_grid)
		var yanked := wet and world.ropes[i].stretch >= TAUT
		if _hit & (1 << i) == 0 and (yanked or _in_lane(h.position, HumanSim.RADIUS)):
			_hit |= 1 << i
			hits[i] += 1
			world.autopilots[i].stumble_to(h, h.position + facing * 4.0)
	if timer > 0.0:
		return
	if covered and reach < SPLASH:
		splashes += 1
		_go(State.WET, WET_TIME)
	else:
		_go(State.REST, REST_TIME)


## How far the water gets: to the first column, or the end of the court.
func _measure(world: SimWorld) -> void:
	var from := mouth()
	var end := _yard(from + facing * LANE)
	reach = minf(LANE, _flat(end, from))
	covered = false
	var g := world.solid_grid
	var mid := from + facing * (LANE * 0.5)
	g.near(mid.x, mid.z, LANE * 0.5, 0.0, _near)
	for i in _near:
		var s := g.solids[i]
		if not _column_like(g, i, s):
			continue
		var to := Vector3(s.center.x - from.x, 0.0, s.center.z - from.z)
		var along := to.dot(facing)
		var off := absf(to.x * facing.z - to.z * facing.x)
		if along > 0.0 and along - s.radius() < reach and off < s.radius() + COVER:
			reach = maxf(0.0, along - s.radius())
			covered = true


func _in_lane(p: Vector3, r: float) -> bool:
	var to := Vector3(p.x - pos.x, 0.0, p.z - pos.z)
	var along := to.dot(facing)
	var off := absf(to.x * facing.z - to.z * facing.x)
	return along > 0.0 and along < HEAD + reach and off < LANE_HALF + r


func _step_wet(world: SimWorld) -> void:
	if _booped(world, BOOP):
		boops += 1
		_worn(1)
	elif timer <= 0.0:
		_prowl()


## Round to the front of them, quick, until the middle of him is in the way.
func _step_cross(world: SimWorld, dt: float) -> void:
	_circle(world, CROSS_SPEED, dt)
	var h := world.humans[prey]
	var to := spine[LIE_JOINT] - h.position
	var far := _flat(spine[LIE_JOINT], h.position)
	if far > LIE_NEAR and far < LIE_FAR and to.dot(_heading(h)) > far * LIE_AHEAD:
		_go(State.LIE, LIE_TIME)
	elif timer <= 0.0:
		_go(State.AIM, AIM_TIME)


## A statue, he says. Whoever is looking at a phone finds out.
func _step_lie(world: SimWorld) -> void:
	for i in world.humans.size():
		var h := world.humans[i]
		if lies_by(h.position) < TRIP:
			trips += 1
			hits[i] += 1
			world.autopilots[i].stumble_to(h, h.position + _heading(h) * 4.0)
			_go(State.REST, REST_TIME)
			return
	if _booped(world, BOOP):
		boops += 1
		_worn(1)
	elif timer <= 0.0:
		_prowl()


## Meters from p to him, tail and all.
func lies_by(p: Vector3) -> float:
	var least := _flat(p, mouth())
	for k in JOINTS - 2:
		least = minf(least, _flat(p, spine[k]))
	return least


## Nose down, he finds the freshest of her prints that is near him.
func _step_scent(world: SimWorld, dt: float) -> void:
	if scent.is_empty():
		_go(State.REST, REST_TIME)
		return
	_run(world, scent[_closest()], AIM_SPEED, TURN_FAST, dt)
	if timer <= 0.0:
		scent = scent.slice(_closest())
		_go(State.CHASE, CHASE_TIME)


func _closest() -> int:
	var best := 0
	for k in scent.size():
		if _flat(scent[k], pos) <= _flat(scent[best], pos):
			best = k
	return best


## Print by print, wherever they go, and past your human as if they were not
## there. Round a column, and there is his own tail.
func _step_chase(world: SimWorld, dt: float) -> void:
	while scent.size() > 1 and _flat(scent[0], pos) < 0.4:
		scent.remove_at(0)
	var going := minf(1.0, (CHASE_TIME - timer) / CHASE_UP)
	_run(world, scent[0], lerpf(CHASE_FROM, CHASE_SPEED, going), TURN_FAST * 1.6, dt)
	if _knotted(world):
		knots += 1
		if part() == 2:
			wear += 1
		_go(State.KNOT, KNOT_TIME)
		return
	for i in world.humans.size():
		var h := world.humans[i]
		var d := world.dogs[i]
		if _flat(d.position, nose()) < CATCH:
			hits[i] += 1
			world.autopilots[i].stumble_to(h, d.position)
			_knock(d, pos, KNOCK, world.solid_grid)
			_go(State.REST, REST_TIME)
			return
	if timer <= 0.0:
		_go(State.REST, REST_TIME)


## Whether he has gone most of the way round one column, all of him.
func _knotted(world: SimWorld) -> bool:
	var g := world.solid_grid
	g.near(pos.x, pos.z, KNOT_NEAR, 0.0, _near)
	for i in _near:
		var s := g.solids[i]
		if not _column_like(g, i, s) or _flat(s.center, pos) > KNOT_NEAR:
			continue
		if absf(body.wound(s.center)) >= KNOT:
			return true
	return false


static func _column_like(g: SolidGrid, i: int, s: Solid) -> bool:
	return s.kind.shape == KindRecord.Shape.POLE and g.blocker[i] == 1 and s.half.y > 0.5


## Her prints: always the last few, and every one while he is on them.
func _sniff(world: SimWorld) -> void:
	var at := world.dogs[prey].position
	if scent.is_empty() or _flat(scent[-1], at) >= SCENT_STEP:
		scent.append(at)
	if state != State.CHASE and scent.size() > SCENTS:
		scent.remove_at(0)


func _booped(world: SimWorld, r: float) -> bool:
	for d in world.dogs:
		if _flat(d.position, nose()) < r:
			return true
	return false


## He is down, and worn by it where `in_part` is what this part asks.
func _worn(in_part: int) -> void:
	if part() == in_part:
		wear += 1
	_go(State.DOWN, DOWN_TIME)


func spin_target() -> Vector3:
	var live := state not in [State.WAKE, State.DOWN, State.KNOT, State.HOME, State.SETTLED]
	return pos if part() < 3 and on_ground() and live else Vector3.INF


func _spin_body_radius() -> float:
	return BODY + 0.6


## Out of fight: up his column, down it again, and home.
func _step_end(world: SimWorld, dt: float) -> void:
	match state:
		State.HOME:
			var foot := _column + Vector3(0.0, 0.0, DracWays.HUG_R + BODY)
			_run(world, foot, HOME_SPEED, TURN_FAST, dt)
			if _flat(pos, foot) < 0.45:
				_path = DracWays.up(_column)
				_go(State.CLIMB, 0.0)
		State.CLIMB:
			if _crawl(CLIMB_SPEED * dt):
				tied = false
				_go(State.HUG, 0.0)
		State.HUG:
			slid = maxf(0.0, slid - dt / SLIP_TIME)
			_seen = _seen or _flat(world.humans[prey].position, _column) < LOOKS
			for rope in world.ropes:
				if absf(MissionSim.turns_round(rope, _column)) >= TIE and slid <= 0.0:
					tied = true
					_go(State.SLIP, SLIP_TIME)
					return
		State.SLIP:
			slid = 1.0 - timer / SLIP_TIME
			if timer <= 0.0:
				_go(State.NOSE, NOSE_TIME)
		State.NOSE:
			if _booped(world, NOSE_BOOP):
				_path = DracWays.home(_column, _home)
				_unpile()
				_go(State.SETTLED, 0.0)
				for h in world.humans:  # no more rounds: home
					h.next = maxi(h.next, h.route.size() - 2)
			elif timer <= 0.0:
				_go(State.HUG, 0.0)
		State.SETTLED:
			if not bronze and _crawl(LEAVE_SPEED * dt):
				bronze = true


## Where he lies in his pile is where he is from now on.
func _unpile() -> void:
	body.settle(_down)
	pos.y = _down(pos.y)
	slid = 0.0


func _down(y: float) -> float:
	var up := y - _column.y
	return _column.y + lerpf(up, maxf(0.0, up - DracWays.HUG_LOW) * PILE, slid)


## Along `_path` by `most` meters; true once he is at the end of it.
func _crawl(most: float) -> bool:
	while not _path.is_empty():
		var to := _path[0] - pos
		var far := to.length()
		if far > 1e-6 and Vector2(to.x, to.z).length() > 0.02:
			_look(SimMath.atan2(to.z, to.x))
		if far > most:
			pos += to * (most / far)
			body.trace(pos)
			return false
		pos = _path[0]
		body.trace(pos)
		most -= far
		_path.remove_at(0)
	return true


## On towards `at`: he only ever goes the way he faces.
func _run(world: SimWorld, at: Vector3, speed: float, rate: float, dt: float) -> void:
	if _flat(at, pos) > 0.1:
		_turn(_bearing(at), rate, dt)
	var to := Collide.push_out_near(world.solid_grid, pos + facing * (speed * dt), BODY, HEIGHT)
	pos.x = to.x
	pos.z = to.z
	body.trace(pos)


## His joints after him, and down if he has slid down his column.
func _follow() -> void:
	body.follow(pos)
	spine = body.spine.duplicate()
	if slid > 0.0:
		for k in JOINTS:
			spine[k].y = _down(spine[k].y)


## Nobody stands inside him. His tail they step over.
func _keep_off(world: SimWorld) -> void:
	for k in TORSO + 1:
		var c := mouth() if k == TORSO else spine[k]
		for d in world.dogs:
			var by := _beside(d.position, c, BODY + d.radius)
			if by != d.position:
				d.position = by
				d.collide(world.solid_grid)
		for h in world.humans:
			var at := _beside(h.position, c, BODY + HumanSim.RADIUS)
			if at != h.position:
				h.position = at
				h.collide(world.solid_grid)


## The way your human is walking.
static func _heading(h: HumanSim) -> Vector3:
	var v := Vector3(h.velocity.x, 0.0, h.velocity.z)
	return v.normalized() if v.length() > 0.3 else h.facing


func _yard(p: Vector3) -> Vector3:
	return Vector3(
		clampf(p.x, _column.x + YARD.position.x, _column.x + YARD.end.x),
		_column.y,
		clampf(p.z, _column.z + YARD.position.y, _column.z + YARD.end.y)
	)
