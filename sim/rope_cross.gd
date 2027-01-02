class_name RopeCross
extends RefCounted
## Leash on leash (backlog 23, docs/specs/rope.md, Leash on leash): every
## pair of ropes keeps their segments MIN_SEP apart, so two pairs' leashes
## catch, wind round each other and unwind, and never pass through each
## other. A leash is thin and fast (a sprint moves a point further in a step
## than two leashes are thick), so each pair of segments that comes within
## MEMORY_RADIUS remembers which side of the other it lies on, as poles and
## bars do (RopeObstacles), and is pushed back to that side if a step
## carried it through. Runs once a step after every rope has stepped
## (SimWorld.step); a rope's end points belong to the dog and the hand and
## never move here.

const MIN_SEP := 0.05  # m between centerlines: two 18 mm tubes and a gap
const MEMORY_RADIUS := 0.15  # m: closer than this, a segment pair keeps its side
## Closer than this a leash counts as caught on the other (RopeSim.crossing).
const CATCH := 0.1  # m
const ITERATIONS := 3
## Only a crossing inside both segments has a side; near an end the closest
## points slide off and the side means nothing.
const INTERIOR := 0.02
## Below this the two segments are near parallel: their normal is noise.
const PARALLEL := 1e-6
const SEGS := RopeSim.N - 1
## Within this of MIN_SEP after the passes, two segments touch and grip.
const TOUCH := 0.01  # m
## m: the most a crossing's grip moves it in a step, so a fast slide is
## slowed, never thrown back.
const GRIP_CAP := 0.02
## Floor on the sum of squared weights a correction is shared by. Near a
## fixed end only a small weight is left, and dividing by its square would
## throw that point metres (1 / weight times the move): with the floor no
## point moves more than four times its share of it.
const MIN_DEN := 0.25
## m added to each rope's reach in the quick test that two are apart.
const SPHERE_PAD := 1.0
## Segments per coarse box in the candidate search.
const CHUNK := 4

## Per rope pair (i < j, in order), per segment pair a * SEGS + b: the side
## remembered, 0 none, 1 along the cross normal, 2 against it.
var sides: Array[PackedByteArray] = []
## Segment pairs within CATCH of another leash at the end of the last
## step, per rope (RopeSim.crossing): a leash this near another drops free
## chord mode and hangs on its full reel, as near a pole, so it can drape
## over the other instead of passing straight above or below it.
var held := PackedInt32Array()
## The same count for the two players' leashes alone (ropes 0 and 1), without
## the crowd's: what CoopSim reads. Made new each step, so not in the hash.
var pairs_close := 0
## Segment pairs that ended a step on the other side from the one they
## remembered: a leash through a leash. Never counted in the hash; the
## tests and the soak hold it at zero.
var slips := 0
## Stick-slip at a crossing (backlog 23b). Off only in tests that measure
## what it holds.
var grip := true

## Per rope pair: the keys whose side is set, so forgetting is cheap.
var _live: Array[PackedInt32Array] = []
var _alo := PackedVector3Array()
var _ahi := PackedVector3Array()
var _blo := PackedVector3Array()
var _bhi := PackedVector3Array()
var _aclo := PackedVector3Array()
var _achi := PackedVector3Array()
var _bclo := PackedVector3Array()
var _bchi := PackedVector3Array()


func _init(ropes: int) -> void:
	@warning_ignore("integer_division")
	var pairs := ropes * (ropes - 1) / 2
	for _k in pairs:
		var s := PackedByteArray()
		s.resize(SEGS * SEGS)
		sides.append(s)
		_live.append(PackedInt32Array())
	held.resize(ropes)
	_alo.resize(SEGS)
	_ahi.resize(SEGS)
	_blo.resize(SEGS)
	_bhi.resize(SEGS)
	@warning_ignore("integer_division")
	var chunks := (SEGS + CHUNK - 1) / CHUNK
	_aclo.resize(chunks)
	_achi.resize(chunks)
	_bclo.resize(chunks)
	_bchi.resize(chunks)


## Holds every pair of `ropes` apart and records how many segment pairs
## each rope had in contact in `RopeSim.crossing`.
func step(ropes: Array[RopeSim]) -> void:
	held.fill(0)
	pairs_close = 0
	var k := 0
	for i in ropes.size():
		for j in range(i + 1, ropes.size()):
			_pair(ropes[i], ropes[j], k, i, j)
			k += 1
	for i in ropes.size():
		ropes[i].crossing = held[i]


func write_state(out: StreamPeerBuffer) -> void:
	for s in sides:
		out.put_data(s)
	for n in held:
		out.put_32(n)


func _pair(a: RopeSim, b: RopeSim, k: int, ia: int, ib: int) -> void:
	var pa := a.points
	var pb := b.points
	var side := sides[k]
	var near := PackedInt32Array()
	if not _apart(a, b):
		near = _candidates(pa, pb)
	# Forget every side but the candidates': a pair that drifted apart has
	# none, and only the sides remembered last step can be set.
	var kept := PackedByteArray()
	kept.resize(near.size())
	for c in near.size():
		kept[c] = side[near[c]]
	for key in _live[k]:
		side[key] = 0
	for c in near.size():
		side[near[c]] = kept[c]
	if near.is_empty():
		_live[k] = PackedInt32Array()
		return
	# Another pass only while the last one moved something.
	var close := 0
	var touching := PackedInt32Array()
	for _it in ITERATIONS:
		var moved := false
		close = 0
		touching.clear()
		for key in near:
			var r := _hold(pa, pb, key, side)
			close += mini(r, 1)
			moved = moved or r == 3
			if r >= 2:
				touching.append(key)
		if not moved:
			break
	held[ia] += close
	held[ib] += close
	if ia == 0 and ib == 1:
		pairs_close = close
	var free := a.whirl or b.whirl or a.free_slip > 0.0 or b.free_slip > 0.0
	var slip := slip_of(a.stretch, b.stretch, free) if grip else 1.0
	if slip < 1.0:
		for key in touching:
			_grip(a, b, key, 1.0 - slip)
	var live := PackedInt32Array()
	for key in near:
		if side[key] != 0:
			live.append(key)
	_live[k] = live


## How much of a crossing's slide along both leashes it keeps, as a pole
## keeps of a coil's (RopeSim.pole_slip): the tauter leash rules, and a
## leash in free slip or a whirl does not grip.
static func slip_of(stretch_a: float, stretch_b: float, free: bool) -> float:
	if free:
		return 1.0
	return RopeSim.pole_slip(maxf(stretch_a, stretch_b))


## Where segment pair `key` touches, takes back `hold` of the two leashes'
## sliding past each other this step, at most GRIP_CAP: the contact points
## move back together across the contact, the move they make toward or
## away from each other untouched. Moving the points and not `prev` takes
## the same share off the velocity each carries into the next step. A point
## touching an obstacle has its own grip there (RopeSim) and stays put.
static func _grip(a: RopeSim, b: RopeSim, key: int, hold: float) -> void:
	@warning_ignore("integer_division")
	var s := key / SEGS
	var t := key % SEGS
	var pa := a.points
	var pb := b.points
	var uv := _closest(pa[s], pa[s + 1], pb[t], pb[t + 1])
	var u := uv.x
	var v := uv.y
	var d := pa[s].lerp(pa[s + 1], u) - pb[t].lerp(pb[t + 1], v)
	var dist := d.length()
	if dist < 1e-9:
		return
	var n := d / dist
	var va := (pa[s] - a.prev[s]).lerp(pa[s + 1] - a.prev[s + 1], u)
	var vb := (pb[t] - b.prev[t]).lerp(pb[t + 1] - b.prev[t + 1], v)
	var rel := va - vb
	var move := -(rel - n * n.dot(rel)) * hold
	if move.length_squared() > GRIP_CAP * GRIP_CAP:
		move = move.normalized() * GRIP_CAP
	var w_a0 := 0.0 if s == 0 or a.touch[s] >= 0 else 1.0 - u
	var w_a1 := 0.0 if s + 1 == RopeSim.N - 1 or a.touch[s + 1] >= 0 else u
	var w_b0 := 0.0 if t == 0 or b.touch[t] >= 0 else 1.0 - v
	var w_b1 := 0.0 if t + 1 == RopeSim.N - 1 or b.touch[t + 1] >= 0 else v
	var den := w_a0 * w_a0 + w_a1 * w_a1 + w_b0 * w_b0 + w_b1 * w_b1
	if den < 1e-9:
		return
	var l := move / maxf(den, MIN_DEN)
	pa[s] += l * w_a0
	pa[s + 1] += l * w_a1
	pb[t] -= l * w_b0
	pb[t + 1] -= l * w_b1


## Whether two ropes cannot touch: every point of a rope lies within half
## its length of the middle of its ends (it is no longer than that path).
## The length is measured before the tug and the cap move the ends, so
## SPHERE_PAD covers what they add.
static func _apart(a: RopeSim, b: RopeSim) -> bool:
	var ca := (a.points[0] + a.points[RopeSim.N - 1]) * 0.5
	var cb := (b.points[0] + b.points[RopeSim.N - 1]) * 0.5
	var reach := (a.length + b.length) * 0.5 + SPHERE_PAD + MEMORY_RADIUS
	return ca.distance_squared_to(cb) > reach * reach


## Segment pairs (keys s * SEGS + t) whose boxes come within
## MEMORY_RADIUS: chunks of CHUNK segments first, then segments, each
## segment's box built only once a chunk of it meets the other rope's.
func _candidates(pa: PackedVector3Array, pb: PackedVector3Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	_chunk_boxes(pa, _aclo, _achi, MEMORY_RADIUS)
	_chunk_boxes(pb, _bclo, _bchi, 0.0)
	var a_done := 0
	var b_done := 0
	for ca in _aclo.size():
		for cb in _bclo.size():
			if not _meet(_aclo[ca], _achi[ca], _bclo[cb], _bchi[cb]):
				continue
			if a_done & (1 << ca) == 0:
				_boxes(pa, _alo, _ahi, MEMORY_RADIUS, ca)
				a_done |= 1 << ca
			if b_done & (1 << cb) == 0:
				_boxes(pb, _blo, _bhi, 0.0, cb)
				b_done |= 1 << cb
			var t_end := mini(cb * CHUNK + CHUNK, SEGS)
			for s in range(ca * CHUNK, mini(ca * CHUNK + CHUNK, SEGS)):
				var lo := _alo[s]
				var hi := _ahi[s]
				for t in range(cb * CHUNK, t_end):
					var blo := _blo[t]
					var bhi := _bhi[t]
					if (
						hi.x >= blo.x
						and lo.x <= bhi.x
						and hi.z >= blo.z
						and lo.z <= bhi.z
						and hi.y >= blo.y
						and lo.y <= bhi.y
					):
						out.append(s * SEGS + t)
	return out


## Pushes segment pair `key` (s of `pa`, t of `pb`) apart if they are
## closer than MIN_SEP or on the wrong side of the one remembered, and
## remembers the side they end on. 0 when they lie past CATCH, 1 within
## it, 2 touching (within TOUCH of MIN_SEP), 3 pushed.
func _hold(pa: PackedVector3Array, pb: PackedVector3Array, key: int, side: PackedByteArray) -> int:
	@warning_ignore("integer_division")
	var s := key / SEGS
	var t := key % SEGS
	var a0 := pa[s]
	var a1 := pa[s + 1]
	var b0 := pb[t]
	var b1 := pb[t + 1]
	var st := _closest(a0, a1, b0, b1)
	var u := st.x
	var v := st.y
	var p := a0.lerp(a1, u)
	var q := b0.lerp(b1, v)
	var d := p - q
	var dist := d.length()
	if dist >= MEMORY_RADIUS:
		side[key] = 0
		return 0
	var n := (a1 - a0).cross(b1 - b0)
	var inside := u > INTERIOR and u < 1.0 - INTERIOR and v > INTERIOR and v < 1.0 - INTERIOR
	var has_n := n.length_squared() > PARALLEL and inside
	var dir := Vector3.ZERO
	var gap := 0.0
	if has_n:
		n = n.normalized()
		var now := d.dot(n)
		var was := side[key]
		if was != 0:
			var want := 1.0 if was == 1 else -1.0
			if now * want < MIN_SEP:
				dir = n * want
				gap = MIN_SEP - now * want
	if gap <= 0.0 and dist < MIN_SEP:
		dir = d / dist if dist > 1e-9 else (n if has_n else Vector3.UP)
		gap = MIN_SEP - dist
	if gap > 0.0:
		_push(pa, pb, s, t, u, v, dir * gap)
	if has_n:
		var after := (pa[s].lerp(pa[s + 1], u) - pb[t].lerp(pb[t + 1], v)).dot(n)
		var now_side := 1 if after >= 0.0 else 2
		if side[key] != 0 and side[key] != now_side:
			slips += 1
		side[key] = now_side
	else:
		side[key] = 0
	if gap > 0.0:
		return 3
	if dist < MIN_SEP + TOUCH:
		return 2
	return 1 if dist < CATCH else 0


## Moves the four points so the closest points part by `move`, each by its
## share; the ropes' end points (the dog and the hand) stay put.
static func _push(
	pa: PackedVector3Array,
	pb: PackedVector3Array,
	s: int,
	t: int,
	u: float,
	v: float,
	move: Vector3
) -> void:
	var w_a0 := 0.0 if s == 0 else 1.0 - u
	var w_a1 := 0.0 if s + 1 == RopeSim.N - 1 else u
	var w_b0 := 0.0 if t == 0 else 1.0 - v
	var w_b1 := 0.0 if t + 1 == RopeSim.N - 1 else v
	var den := w_a0 * w_a0 + w_a1 * w_a1 + w_b0 * w_b0 + w_b1 * w_b1
	if den < 1e-9:
		return
	var l := move / maxf(den, MIN_DEN)
	pa[s] += l * w_a0
	pa[s + 1] += l * w_a1
	pb[t] -= l * w_b0
	pb[t + 1] -= l * w_b1


## The parameters (u on a0-a1, v on b0-b1, each in [0, 1]) of the closest
## points of two segments.
static func _closest(a0: Vector3, a1: Vector3, b0: Vector3, b1: Vector3) -> Vector2:
	var da := a1 - a0
	var db := b1 - b0
	var r := a0 - b0
	var aa := da.dot(da)
	var bb := db.dot(db)
	var f := db.dot(r)
	if aa < 1e-12 and bb < 1e-12:
		return Vector2.ZERO
	if aa < 1e-12:
		return Vector2(0.0, clampf(f / bb, 0.0, 1.0))
	var c := da.dot(r)
	if bb < 1e-12:
		return Vector2(clampf(-c / aa, 0.0, 1.0), 0.0)
	var ab := da.dot(db)
	var den := aa * bb - ab * ab
	var u := clampf((ab * f - c * bb) / den, 0.0, 1.0) if den > 1e-12 else 0.0
	var v := (ab * u + f) / bb
	if v < 0.0:
		v = 0.0
		u = clampf(-c / aa, 0.0, 1.0)
	elif v > 1.0:
		v = 1.0
		u = clampf((ab - c) / aa, 0.0, 1.0)
	return Vector2(u, v)


## The boxes of chunk `c`'s segments in `p`, grown by `pad`.
static func _boxes(
	p: PackedVector3Array, lo: PackedVector3Array, hi: PackedVector3Array, pad: float, c: int
) -> void:
	var grow := Vector3.ONE * pad
	for t in range(c * CHUNK, mini(c * CHUNK + CHUNK, SEGS)):
		lo[t] = p[t].min(p[t + 1]) - grow
		hi[t] = p[t].max(p[t + 1]) + grow


## The box round each chunk's points (CHUNK segments, CHUNK + 1 points),
## grown by `pad`.
static func _chunk_boxes(
	p: PackedVector3Array, clo: PackedVector3Array, chi: PackedVector3Array, pad: float
) -> void:
	var grow := Vector3.ONE * pad
	for c in clo.size():
		var l := p[c * CHUNK]
		var h := l
		for t in range(c * CHUNK + 1, mini(c * CHUNK + CHUNK, SEGS) + 1):
			l = l.min(p[t])
			h = h.max(p[t])
		clo[c] = l - grow
		chi[c] = h + grow


static func _meet(alo: Vector3, ahi: Vector3, blo: Vector3, bhi: Vector3) -> bool:
	return not (
		ahi.x < blo.x
		or alo.x > bhi.x
		or ahi.z < blo.z
		or alo.z > bhi.z
		or ahi.y < blo.y
		or alo.y > bhi.y
	)
