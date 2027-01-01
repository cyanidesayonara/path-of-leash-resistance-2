class_name DogBusiness
extends RefCounted
## Sniff, mark and dig (docs/specs/dog-business.md): held on their own
## buttons near a spot that offers them, each fills while the dog is nearly
## still and is done once per dog per spot. Spots are the solids whose kind
## lists business in the registry. Steps after the dogs move; in the hash.

enum Act { NONE = 0, SNIFF = 1, MARK = 2, DIG = 4 }

const ACTS: Dictionary[String, int] = {"sniff": Act.SNIFF, "mark": Act.MARK, "dig": Act.DIG}
## The input bits for any act, in the order acts are tried.
const BUTTONS := InputFrame.Act.SNIFF | InputFrame.Act.MARK | InputFrame.Act.DIG
## How near a spot's edge the dog's centre must be.
const REACH := 0.45  # m
## Faster than this and an act empties: a yank interrupts it.
const STILL := 0.6  # m/s
## Seconds each act takes to fill (PoLR 1).
const SNIFF_TIME := 0.8
const MARK_TIME := 0.7
const DIG_TIME := 1.3
## The bladder drains this much a second of marking; full is 1.
const MARK_DRAIN := 0.16

## The solids that offer business, in layout order.
var spots: Array[Solid] = []
## Which of them are not there just now (BlanketSim).
var gone := PackedByteArray()
## Per dog: the act being filled, its spot index (-1 none) and progress (s).
var act := PackedInt32Array()
var spot := PackedInt32Array()
var progress := PackedFloat64Array()
var bladder := PackedFloat64Array()
## Per dog: how fast she digs, times Millie (DogKind, hashed with her).
var dig_rate := PackedFloat64Array()
## Per dog, per spot: the Act bits done there.
var done: Array[PackedByteArray] = []
## Acts finished, over every dog: sniffs, marks and digs.
var sniffs := 0
var marks := 0
var digs := 0
## Per dog: her own marks and digs, what her own human scolds (HumanMoodSim).
## Not in the hash: `done` holds the same acts.
var naughty := PackedInt32Array()


func _init(solids: Array[Solid], dogs: int) -> void:
	for s in solids:
		if s.kind.business != 0:
			spots.append(s)
	gone.resize(spots.size())
	act.resize(dogs)
	spot.resize(dogs)
	spot.fill(-1)
	progress.resize(dogs)
	bladder.resize(dogs)
	bladder.fill(1.0)
	dig_rate.resize(dogs)
	dig_rate.fill(1.0)
	naughty.resize(dogs)
	for _i in dogs:
		var bits := PackedByteArray()
		bits.resize(spots.size())
		done.append(bits)


## Dog i at `p` this tick, having moved at `speed` over it (her own legs,
## the leash and collisions together), holding `intent`.
func step(i: int, p: Vector3, speed: float, intent: InputFrame, dt: float) -> void:
	var want := wanted(intent)
	var at := -1
	if want != Act.NONE and (want != Act.MARK or bladder[i] > 0.0):
		at = nearest(i, p, want)
	if at < 0 or speed > STILL or at != spot[i] or want != act[i]:
		progress[i] = 0.0
	act[i] = want if at >= 0 else Act.NONE
	spot[i] = at
	if at < 0 or speed > STILL:
		return
	progress[i] += dt * (dig_rate[i] if want == Act.DIG else 1.0)
	if want == Act.MARK:
		bladder[i] = maxf(0.0, bladder[i] - MARK_DRAIN * dt)
	if progress[i] >= time_of(want):
		done[i][at] |= want
		match want:
			Act.SNIFF:
				sniffs += 1
			Act.MARK:
				marks += 1
				naughty[i] += 1
			Act.DIG:
				digs += 1
				naughty[i] += 1
		progress[i] = 0.0
		act[i] = Act.NONE
		spot[i] = -1


## Done counts by act.
func count(a: Act) -> int:
	match a:
		Act.SNIFF:
			return sniffs
		Act.MARK:
			return marks
		Act.DIG:
			return digs
	return 0


## Which spot the solid `s` is, or -1: by its id, as a world has copies of its
## own of the ones it may move (PilonaSim.own) and a goal names the layout's.
func spot_of(s: Solid) -> int:
	for k in spots.size():
		if spots[k].id == s.id:
			return k
	return -1


## Whether any dog has done `a` at the solid `s`.
func done_at(s: Solid, a: Act) -> bool:
	var at := spot_of(s)
	if at < 0:
		return false
	for bits in done:
		if bits[at] & a != 0:
			return true
	return false


## The nearest spot within reach of `p` that offers `a` and dog i has not
## done it at, or -1.
func nearest(i: int, p: Vector3, a: int) -> int:
	var best := -1
	var best_gap := REACH
	for k in spots.size():
		var s := spots[k]
		if s.kind.business & a == 0 or done[i][k] & a != 0 or gone[k] == 1:
			continue
		if _on_other_floor(s, p):
			continue
		var g := Collide.gap(s, p)
		if g <= best_gap:
			best = k
			best_gap = g
	return best


## What dog i could still do at the nearest spot in reach of `p`: its index
## and the Act bits left, for the prompt; [-1, 0] when none.
func offer(i: int, p: Vector3) -> Array[int]:
	var best := -1
	var best_gap := REACH
	for k in spots.size():
		var left := spots[k].kind.business & ~done[i][k]
		if left == 0 or gone[k] == 1:
			continue
		if _on_other_floor(spots[k], p):
			continue
		var g := Collide.gap(spots[k], p)
		if g <= best_gap:
			best = k
			best_gap = g
	if best < 0:
		return [-1, 0]
	var bits := spots[best].kind.business & ~done[i][best]
	if bladder[i] <= 0.0:
		bits &= ~Act.MARK
	return [best, bits]


## How far along dog i's act is, 0 to 1.
func share(i: int) -> float:
	return clampf(progress[i] / time_of(act[i]), 0.0, 1.0) if act[i] != Act.NONE else 0.0


func write_state(out: StreamPeerBuffer) -> void:
	for i in act.size():
		out.put_u8(act[i])
		out.put_32(spot[i])
		out.put_double(progress[i])
		out.put_double(bladder[i])
		out.put_data(done[i])
	out.put_32(sniffs)
	out.put_32(marks)
	out.put_32(digs)


## A bed on the roof is not for a dog on the street under it, nor the other
## way round (docs/specs/dollhouse.md).
static func _on_other_floor(s: Solid, p: Vector3) -> bool:
	return s.bottom() > p.y + HumanSim.STOREY_OFF or s.top() < p.y - HumanSim.STOREY_OFF


## The act held: sniff over mark over dig when more than one is.
static func wanted(intent: InputFrame) -> Act:
	if intent.held(InputFrame.Act.SNIFF):
		return Act.SNIFF
	if intent.held(InputFrame.Act.MARK):
		return Act.MARK
	if intent.held(InputFrame.Act.DIG):
		return Act.DIG
	return Act.NONE


static func time_of(a: int) -> float:
	match a:
		Act.SNIFF:
			return SNIFF_TIME
		Act.MARK:
			return MARK_TIME
		Act.DIG:
			return DIG_TIME
	return 1.0
