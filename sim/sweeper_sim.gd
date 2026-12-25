class_name SweeperSim
extends BossSim
## La Neteja (docs/specs/chases.md): a street sweeper on its dawn round, up
## the same streets as the walk. It wets the paving ahead of itself, and your
## human, eyes on the phone, slides on it: the leash tows them behind the dog
## like a skier. The water is all the speed there is, so the way to outrun the
## machine is to stay just in front of it. Bins pulled over by the leash go
## under the brushes and choke it. Two scooters left in the street jam it, and
## a lost chase goes on from the last. No luck in it.

enum State { START, SWEEP, JAM, DONE }
enum Junk { BIN, BAG }
enum Fate { UP, DOWN, GONE }

const START_GAP := 13.0  # m behind the humans
const START_TIME := 2.2  # s of revving
const JAM_TIME := 5.0  # s
const JAMS: Array[float] = [0.36, 0.64]  # shares of the way
const SPEEDS: Array[float] = [4.0, 4.6, 5.1]  # m/s, by part
const EAGER := 1.7  # times that when it is left behind
const LEFT_BEHIND := 19.0  # m
const WET := 14.0  # m of water ahead of the brushes
const SOAK := 4.0  # 1/s, how fast soles get wet
const DRY := 1.1  # 1/s, and dry
const LAT_SPEED := 0.9  # m/s it can swerve after you
const LAT_MOST := 2.6  # m
const CORNER := 2.0  # m it cuts a corner by
const NOSE := 2.0  # m from its middle to the front of the brushes
const TAIL := 1.7  # m
const HALF := 1.25  # m, brushes and all
const SHOVE := 7.0  # m/s, out of the brushes
const GRACE := 1.8  # s
const HOSE := 1.2  # s level with someone out of its reach before it hoses them
const DAZED := 0.45  # of its speed, just after it has swept someone up
const CHOKED := 0.3  # and with a bin in the brushes
const CHOKE_TIME := 1.7  # s
const CLOSE := 5.5  # m from the brushes: in the spray
const CRASH := 4.6  # m/s into a wall that costs the phone
const BOUNCE := 0.35
const BIN_R := 0.36  # m
const BIN_TALL := 1.05  # m
const BAG_R := 0.4  # m
const BIN_COST := 0.35  # of the speed kept
const BAG_COST := 0.86
const ROW := 9.0  # m between rows of junk
const FIRST_ROW := 14.0  # m
const CLEAR_CORNER := 6.0  # m
## Rows of junk across the street: meters aside and what it is, in turn.
const ROWS: Array[Array] = [
	[Vector2(-1.4, Junk.BIN), Vector2(1.9, Junk.BAG)],
	[Vector2(1.5, Junk.BIN), Vector2(2.5, Junk.BIN), Vector2(-1.6, Junk.BAG)],
	[Vector2(0.0, Junk.BIN), Vector2(-2.6, Junk.BAG), Vector2(2.6, Junk.BAG)],
	[Vector2(-2.4, Junk.BIN), Vector2(-1.4, Junk.BIN), Vector2(0.9, Junk.BAG)],
	[Vector2(0.6, Junk.BIN), Vector2(-0.9, Junk.BAG)],
	[Vector2(2.2, Junk.BIN), Vector2(-2.2, Junk.BIN), Vector2(0.0, Junk.BAG)],
]

## What a chase goal can count (MissionGoal).
const TALLIES: Array[String] = ["fed", "spray", "speed"]

var state: State = State.START
var track: ChaseTrack
## How far along and aside its middle is, and how fast it is going.
var along := 0.0
var aside := 0.0
var speed := 0.0
var choke := 0.0
## Per pair: how far along the human is, how wet their soles are (0 to 1),
## seconds since they were last swept up, and how fast they are going.
var went := PackedFloat64Array()
var slick := PackedFloat64Array()
var grace := PackedFloat64Array()
## Seconds each has been level with the brushes, where they cannot reach.
var level := PackedFloat64Array()
## Junk in the street.
var junk := PackedVector3Array()
var kinds := PackedByteArray()
var fates := PackedByteArray()
## The way each was sent.
var sent := PackedVector3Array()
## For the goals: bins fed to it, seconds in its spray, the most km/h.
var fed := 0
var sprayed := 0.0
var fastest := 0.0
var sweeps := 0


func _init(m: Mission, pairs: int) -> void:
	var way: Array[Vector3] = [m.start_human]
	way.append_array(m.route)
	track = ChaseTrack.new(way)
	hits.resize(pairs)
	went.resize(pairs)
	slick.resize(pairs)
	grace.resize(pairs)
	level.resize(pairs)
	along = -START_GAP
	_put()


func parts() -> Array[int]:
	return [1, 2]


func settled() -> bool:
	return state == State.DONE


func slides(i: int) -> bool:
	return slick[i] > 0.0


func slip(i: int) -> float:
	return slick[i]


func tally(what: String) -> float:
	match what:
		"fed":
			return fed
		"spray":
			return sprayed
	return fastest


func jam_at(n: int) -> float:
	return JAMS[n] * track.length


## The front of the brushes, meters along.
func nose() -> float:
	return along + NOSE


## Meters from the brushes to human i.
func gap(i: int) -> float:
	return went[i] - nose()


func warning() -> float:
	return clampf(timer / START_TIME, 0.0, 1.0) if state == State.START else 0.0


## A lost chase goes on from its last jam: the machine stuck there, the pair
## a little way on.
func place(world: SimWorld) -> void:
	_strew(world.solid_grid)
	if wear == 0:
		return
	state = State.JAM
	along = jam_at(wear - 1) - NOSE
	_put()
	for i in world.humans.size():
		var d := track.dir(nose() + 6.0)
		var by := ChaseTrack.aside(d) * SimWorld.PAIR_OFFSET.x * i
		world.humans[i].position = track.at(nose() + 6.0) + by
		world.dogs[i].position = track.at(nose() + 8.5) + by
		went[i] = nose() + 6.0
		_onward(world.humans[i], went[i])
		world.reset_leash(i)
	for j in junk.size():
		if track.along(junk[j], nose(), track.length) < nose():
			fates[j] = Fate.GONE


func step(world: SimWorld, dt: float) -> void:
	for i in world.humans.size():
		went[i] = track.along(world.humans[i].position, went[i])
		grace[i] = maxf(0.0, grace[i] - dt)
		_soles(i, dt)
		if slides(i):
			_slide(world, i)
		_onward(world.humans[i], went[i])
	_drive(world, dt)
	_junk(world)
	for i in world.humans.size():
		_sweep(world, i)
		if slides(i):
			var v := Vector2(world.humans[i].velocity.x, world.humans[i].velocity.z).length()
			fastest = maxf(fastest, v * 3.6)
			if state == State.SWEEP and gap(i) < CLOSE:
				sprayed += dt


func for_camera() -> Array[Vector4]:
	return []


func write_state(out: StreamPeerBuffer) -> void:
	super(out)
	out.put_u8(state)
	for f: float in [along, aside, speed, choke, sprayed, fastest]:
		out.put_double(f)
	for i in slick.size():
		out.put_double(went[i])
		out.put_double(slick[i])
		out.put_double(grace[i])
		out.put_double(level[i])
	for n: int in [fed, sweeps]:
		out.put_32(n)
	out.put_data(fates)


## Rows of bins and bags put out for collection, where the street has room.
func _strew(grid: SolidGrid) -> void:
	var s := FIRST_ROW
	var n := 0
	while s < track.length - CLEAR_CORNER:
		var free := track.from_corner(s) > CLEAR_CORNER
		for j in JAMS.size():
			free = free and absf(s - jam_at(j)) > CLEAR_CORNER
		if free:
			for it: Vector2 in ROWS[n % ROWS.size()]:
				var p := track.at(s) + ChaseTrack.aside(track.dir(s)) * it.x
				if Collide.push_out_near(grid, p, BAG_R, BIN_TALL) == p:
					junk.append(p)
					kinds.append(int(it.y))
					fates.append(Fate.UP)
					sent.append(Vector3.ZERO)
			n += 1
		s += ROW


func _soles(i: int, dt: float) -> void:
	var ahead := gap(i)
	var wet := state == State.SWEEP and ahead < WET and ahead > -NOSE - TAIL
	slick[i] = clampf(slick[i] + (SOAK if wet else -DRY) * dt, 0.0, 1.0)


## A slide off a wall: the part of the speed that ran into it comes back.
func _slide(world: SimWorld, i: int) -> void:
	var h := world.humans[i]
	if h.velocity.length_squared() > 0.04:
		h.facing = h.velocity.normalized()
	var to := h.position + h.velocity * SimClock.DT
	var push := Collide.push_out_near(world.solid_grid, to, HumanSim.RADIUS, HumanSim.HEIGHT) - to
	push.y = 0.0
	if push.length_squared() < 1e-10:
		return
	var n := push.normalized()
	var into := -h.velocity.dot(n)
	if into <= 0.0:
		return
	h.velocity += n * into * (1.0 + BOUNCE)
	if into > CRASH and grace[i] <= 0.0:
		_crack(i)


## The human's own walk picks up from where the slide left them.
func _onward(h: HumanSim, s: float) -> void:
	# the track starts where they do, a point before the route
	while h.next < h.route.size() and s >= track.at_stop[h.next + 1] - 0.4:
		h.next += 1
	h.arrived = h.next >= h.route.size()


func _drive(world: SimWorld, dt: float) -> void:
	timer += dt
	choke = maxf(0.0, choke - dt)
	var rear := 0
	var home := true
	for i in went.size():
		rear = i if went[i] < went[rear] else rear
		home = home and world.humans[i].arrived
	prey = rear
	match state:
		State.START:
			if timer >= START_TIME:
				_to(State.SWEEP)
		State.JAM:
			if timer >= JAM_TIME:
				_to(State.SWEEP)
		State.SWEEP:
			if wear < JAMS.size() and nose() >= jam_at(wear):
				wear += 1
				_to(State.JAM)
	if home:
		state = State.DONE
	var want := 0.0
	if state == State.SWEEP:
		want = SPEEDS[mini(wear, SPEEDS.size() - 1)]
		if gap(rear) < 0.0:
			want = 0.0  # it never leaves anyone behind it
		elif choke > 0.0:
			want *= CHOKED
		elif grace[rear] > 0.0:
			want *= DAZED
		elif gap(rear) > LEFT_BEHIND:
			want *= EAGER
	speed = move_toward(speed, want, (9.0 if want < speed else 5.0) * dt)
	along += speed * dt
	var h := world.humans[rear].position
	var off := (h - track.at(went[rear])).dot(ChaseTrack.aside(track.dir(went[rear])))
	var swerve := LAT_SPEED * dt if speed > 0.5 else 0.0
	aside = move_toward(aside, clampf(off, -LAT_MOST, LAT_MOST), swerve)
	_put()


func _to(s: State) -> void:
	state = s
	timer = 0.0


func _put() -> void:
	facing = track.heading(along, CORNER)
	pos = track.rounded(along, CORNER) + ChaseTrack.aside(facing) * aside


## Whether `p` is in the machine's way, `r` round: under it or its brushes.
func under(p: Vector3, r: float) -> bool:
	var off := p - pos
	var on := off.dot(facing)
	return on > -TAIL - r and on < NOSE + r and absf(off.dot(ChaseTrack.aside(facing))) < HALF + r


## Whoever the brushes reach is spun round, scrubbed and sent on ahead.
func _sweep(world: SimWorld, i: int) -> void:
	if state != State.SWEEP:
		return
	var h := world.humans[i]
	var caught := grace[i] <= 0.0 and under(h.position, HumanSim.RADIUS)
	level[i] = level[i] + SimClock.DT if gap(i) < 0.3 and grace[i] <= 0.0 else 0.0
	if caught:
		h.position = pos + facing * (NOSE + HumanSim.RADIUS + 0.1) + _side_of(h.position)
		h.collide(world.solid_grid)
	if caught or level[i] > HOSE:
		var on := track.at(went[i] + 6.0) - h.position
		h.velocity = Vector3(on.x, 0.0, on.z).normalized() * SHOVE
		level[i] = 0.0
		slick[i] = 1.0
		sweeps += 1
		_crack(i)
	var d := world.dogs[i]
	if speed > 0.5 and d.air_left <= 0.0 and under(d.position, d.radius):
		d.position = pos + facing * (NOSE + d.radius + 0.3) + _side_of(d.position)
		d.velocity = facing * SHOVE
		d.collide(world.solid_grid)


func _side_of(p: Vector3) -> Vector3:
	var side := ChaseTrack.aside(facing)
	return side * (p - pos).dot(side)


func _crack(i: int) -> void:
	hits[i] += 1
	grace[i] = GRACE


func _junk(world: SimWorld) -> void:
	for j in junk.size():
		if fates[j] == Fate.GONE:
			continue
		var p := junk[j]
		if speed > 0.5 and under(p, BIN_R):
			if fates[j] == Fate.DOWN and kinds[j] == Junk.BIN:
				choke = CHOKE_TIME
				fed += 1
			_send(j, Fate.GONE, facing * speed * 1.6 + _side_of(p) * 2.0)
			continue
		if fates[j] == Fate.DOWN:
			continue
		for i in world.humans.size():
			_meet(world, i, j)


func _meet(world: SimWorld, i: int, j: int) -> void:
	var h := world.humans[i]
	var p := junk[j]
	var bin := kinds[j] == Junk.BIN
	var r := BIN_R if bin else BAG_R
	var off := h.position - p
	off.y = 0.0
	if off.length() < r + HumanSim.RADIUS:
		h.velocity *= BIN_COST if bin else BAG_COST
		_send(j, Fate.DOWN if bin else Fate.GONE, -off.normalized() * 2.0)
		return
	if not bin:
		return
	var d := world.dogs[i]
	var by := d.position - p
	by.y = 0.0
	if d.air_left <= 0.0 and by.length() < r + d.radius and by.length() > 0.01:
		d.position += by.normalized() * (r + d.radius - by.length())
	# the leash across it pulls it over, the way the pair is going
	var rope := world.ropes[i]
	if rope.stretch < 0.8 or absf(off.dot(track.dir(went[i]))) > RopeSim.REST:
		return
	for k in RopeSim.N - 1:
		var a := rope.points[k]
		if a.y > p.y + BIN_TALL:
			continue
		var on := Geometry2D.get_closest_point_to_segment(
			Vector2(p.x, p.z),
			Vector2(a.x, a.z),
			Vector2(rope.points[k + 1].x, rope.points[k + 1].z)
		)
		if on.distance_to(Vector2(p.x, p.z)) < BIN_R * 0.7:
			_send(j, Fate.DOWN, track.dir(went[i]) * 1.6)
			return


func _send(j: int, fate: Fate, way: Vector3) -> void:
	fates[j] = fate
	sent[j] = way
