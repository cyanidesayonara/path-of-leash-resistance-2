class_name SweeperBot
extends RefCounted
## Plays La Neteja (docs/specs/chases.md) by what it shows: runs ahead with
## the leash out, sprints when the brushes are near and picks the side of the
## street that takes her human past the next bins.

const SPRINT: int = InputFrame.Act.SPRINT
const PULL := 6.6  # m from her human: past the reel, so she pulls
const LOOK := 12.0  # m
const SIDES: Array[float] = [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4]

var world: SimWorld
var pair := 0
## Sprints with the brushes nearer than this; more is a more careful player.
var nerve := 9.0
## Goes for the goals: bins over with the leash, close to the brushes.
var greedy := false
var _side := 0.0


func _init(w: SimWorld, p_pair := 0) -> void:
	world = w
	pair = p_pair


func next() -> InputFrame:
	var g: SweeperSim = world.boss
	var s := g.went[pair]
	var human := world.humans[pair].position
	var dog := world.dogs[pair].position
	var bin := _bin_side(g, s, human) if greedy and g.fed < 3 else INF
	_side = bin if bin < INF else _pick(g, s, human)
	# round a corner that is further along the way than it is from them
	var ahead := s + PULL
	var to := _spot(g, ahead)
	while Vector2(to.x - human.x, to.z - human.z).length() < PULL and ahead < s + PULL * 2.0:
		ahead += 0.5
		to = _spot(g, ahead)
	var off := Vector2(to.x - dog.x, to.z - dog.z)
	if off.length() < 0.25:
		return InputFrame.make(Vector2.ZERO)
	var near := g.gap(pair) < (nerve if not greedy or g.sprayed > 9.0 else 5.0)
	return InputFrame.make(_round(g, dog, off.normalized()), SPRINT if near else 0)


## Past the next bin on the far side of it from her human, so the leash takes
## it; INF with none to take.
func _bin_side(g: SweeperSim, s: float, human: Vector3) -> float:
	for j in g.junk.size():
		if g.fates[j] != SweeperSim.Fate.UP or g.kinds[j] != SweeperSim.Junk.BIN:
			continue
		var at := g.track.along(g.junk[j], s)
		if at < s + 0.5 or at > s + 7.5:
			continue
		var way := ChaseTrack.aside(g.track.dir(at))
		var lat := (g.junk[j] - g.track.at(at)).dot(way)
		var mine := (human - g.track.at(s)).dot(way)
		if absf(lat - mine) > 0.75:
			return clampf(lat + signf(lat - mine) * 0.9, -3.4, 3.4)
	return INF


## `way`, turned past a bin her nose is about to meet.
func _round(g: SweeperSim, dog: Vector3, way: Vector2) -> Vector2:
	for j in g.junk.size():
		if g.fates[j] != SweeperSim.Fate.UP or g.kinds[j] != SweeperSim.Junk.BIN:
			continue
		var to := Vector2(g.junk[j].x - dog.x, g.junk[j].z - dog.z)
		var across := way.cross(to)
		if way.dot(to) > 0.0 and to.length() < 1.5 and absf(across) < 0.75:
			return way.rotated(-1.1 if across > 0.0 else 1.1)
	return way


func _spot(g: SweeperSim, s: float) -> Vector3:
	return g.track.at(s) + ChaseTrack.aside(g.track.dir(s)) * _side


## The side with the most room at the rows her human reaches next.
func _pick(g: SweeperSim, s: float, human: Vector3) -> float:
	var best := _side
	var least := INF
	for side in SIDES:
		var cost := absf(side) * 0.15 + absf(side - _side) * 0.1
		for j in g.junk.size():
			if g.fates[j] != SweeperSim.Fate.UP or g.kinds[j] != SweeperSim.Junk.BIN:
				continue
			var at := g.track.along(g.junk[j], s)
			if at < s or at > s + LOOK:
				continue
			var way := ChaseTrack.aside(g.track.dir(at))
			var lat := (g.junk[j] - g.track.at(at)).dot(way)
			var mine := (human - g.track.at(s)).dot(way)
			# her human swings over to her side by the time they are there
			var there := lerpf(mine, side, clampf((at - s) / 5.0, 0.0, 1.0))
			cost += maxf(0.0, 1.1 - absf(lat - there)) * 6.0 / (1.0 + (at - s) * 0.15)
		if cost < least:
			least = cost
			best = side
	return best
