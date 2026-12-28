class_name DracBot
extends RefCounted
## Plays El Drac (docs/specs/bosses.md) by reading what he shows: a column
## between her and the water, a nose for a statue that is not one, and once
## round a column with him after her.

const PLANT: int = InputFrame.Act.PLANT
const SPRINT: int = InputFrame.Act.SPRINT
const LEASH := 4.3  # m
const BEHIND := 0.5  # m past a column's far side
const LAP := 0.95  # m from the middle of a column
const AHEAD := 2.0  # m she keeps in front of him
const NEAR := 4.2  # m, your human from his column
const TALL := 2.0  # m, a column and not a bin
const COVERS: Array[DracSim.State] = [
	DracSim.State.WAKE,
	DracSim.State.PROWL,
	DracSim.State.AIM,
	DracSim.State.SPRAY,
	DracSim.State.REST,
]

var world: SimWorld

var _columns: Array[Solid] = []
var _round: Solid
var _way := 1.0
var _undo: Solid


func _init(w: SimWorld) -> void:
	world = w
	var g: DracSim = w.boss
	for s in w.solids:
		if s.kind.shape == KindRecord.Shape.POLE and s.kind.is_solid() and s.half.y * 2.0 > TALL:
			if g._yard(s.center).distance_to(Vector3(s.center.x, g._column.y, s.center.z)) < 0.1:
				_columns.append(s)


func next() -> InputFrame:
	var g: DracSim = world.boss
	var dog := world.dogs[0].position
	var human := world.humans[0].position
	if not g.state in [DracSim.State.SCENT, DracSim.State.CHASE]:
		_round = null
	if g.state in COVERS:
		return _cover(g, human, dog)
	match g.state:
		DracSim.State.WET, DracSim.State.LIE, DracSim.State.NOSE, DracSim.State.SLIP:
			return _to(g.nose(), dog, SPRINT)
		DracSim.State.SCENT, DracSim.State.CHASE:
			return _lead(g, human, dog)
		DracSim.State.HUG:
			return _wind(g, human, dog)
	return _loose(human, dog)


## Behind the column that is nearest to her, as he sees it; else anywhere
## your human is not in the way, and aside once he has made up his mind.
func _cover(g: DracSim, human: Vector3, dog: Vector3) -> InputFrame:
	if g.state == DracSim.State.SPRAY:
		return InputFrame.make(Vector2.ZERO)
	var best := Vector3.INF
	var least := INF
	for s in _columns:
		var from := Vector2(s.center.x - g.pos.x, s.center.z - g.pos.z)
		if from.length() < 1.6 or from.length() > DracSim.SPLASH - 0.6:
			continue
		var n := from.normalized() * (s.radius() + BEHIND)
		var at := Vector3(s.center.x + n.x, dog.y, s.center.z + n.y)
		var cost := _cost(g, at, human, dog)
		if cost < least:
			least = cost
			best = at
	var aims := g.state == DracSim.State.AIM
	if aims and g.timer < DracSim.LOCK and not g.covered:
		var side := Vector2(-g.facing.z, g.facing.x)
		if side.dot(Vector2(dog.x - g.pos.x, dog.z - g.pos.z)) < 0.0:
			side = -side
		return InputFrame.make(side, SPRINT)
	for k in 12:
		var a := TAU * k / 12.0
		var at := human + Vector3(cos(a), 0.0, sin(a)) * 3.0
		var cost := _cost(g, at, human, dog) + 5.0
		if cost < least:
			least = cost
			best = at
	if not best.is_finite():
		return _beside(human, dog)
	if _far(best, dog) < 0.15:
		return InputFrame.make(Vector2.ZERO)
	return _to(best, dog, SPRINT if aims and _far(best, dog) > 1.0 else 0)


func _cost(g: DracSim, at: Vector3, human: Vector3, dog: Vector3) -> float:
	var open := g._yard(at).distance_to(Vector3(at.x, g._column.y, at.z)) < 0.1
	if _far(at, human) > LEASH or not open:
		return INF
	var cost := _far(at, dog) + 0.5 * _far(at, human)
	var h := Vector2(human.x, human.z)
	# your human is not cover, and not the size of a column
	var on := Geometry2D.get_closest_point_to_segment(
		h, Vector2(g.pos.x, g.pos.z), Vector2(at.x, at.z)
	)
	return cost + (20.0 if on.distance_to(h) < DracSim.LANE_HALF + 0.7 else 0.0)


## Round the column nearest to your human, a little ahead of him.
func _lead(g: DracSim, human: Vector3, dog: Vector3) -> InputFrame:
	if _round == null:
		var least := INF
		for s in _columns:
			var cost := 1.5 * _far(s.center, human) + 0.4 * _far(s.center, dog)
			cost += 3.0 * maxf(0.0, 2.8 - _far(s.center, g.pos))  # room to get going
			if cost < least and _far(s.center, human) > 1.4:
				least = cost
				_round = s
	var gap := _far(dog, g.nose())
	if g.state == DracSim.State.SCENT:
		# the far side of it, and then whichever way unwinds her
		var off := Vector3(_round.center.x - g.pos.x, 0.0, _round.center.z - g.pos.z)
		var at := _round.center + off.normalized() * LAP
		_way = 0.0
		return _to(at, dog, SPRINT) if _far(at, dog) > 0.25 else InputFrame.make(Vector2.ZERO)
	if gap > AHEAD + 1.2 and _far(dog, _round.center) < LAP + 0.4:
		return InputFrame.make(Vector2.ZERO)
	if _way == 0.0:
		_way = _onward(g)
	return _orbit(_round.center, dog, LAP, _way, SPRINT if gap < AHEAD else 0)


## The way her prints already go round the column: he comes along them, so
## the way on is the way out.
func _onward(g: DracSim) -> float:
	var c := _round.center
	var at := g.pos
	var total := 0.0
	for p in g.scent:
		total += SimMath.turn(at.x - c.x, at.z - c.z, p.x - c.x, p.z - c.z)
		at = p
	return 1.0 if total >= 0.0 else -1.0


## Your human walks there by themselves.
func _wind(g: DracSim, human: Vector3, dog: Vector3) -> InputFrame:
	if _far(human, g.column()) > NEAR:
		return _loose(human, dog)
	var turns := MissionSim.turns_round(world.ropes[0], g.column())
	return _orbit(g.column(), dog, LAP, -1.0 if turns > 0.0 else 1.0, 0)


## Off any column the leash is still round, all the way, and then along with
## your human.
func _loose(human: Vector3, dog: Vector3) -> InputFrame:
	var rope := world.ropes[0]
	if _undo == null:
		for s in _columns:
			if absf(MissionSim.turns_round(rope, s.center)) > 0.55 and _far(s.center, dog) < 3.0:
				_undo = s
	if _undo != null:
		var turns := MissionSim.turns_round(rope, _undo.center)
		if absf(turns) > 0.3 and _far(_undo.center, dog) < 3.5:
			return _orbit(_undo.center, dog, LAP, 1.0 if turns > 0.0 else -1.0, 0)
		_undo = null
	return _beside(human, dog)


func _beside(human: Vector3, dog: Vector3) -> InputFrame:
	return _to(human, dog, 0) if _far(human, dog) > 1.8 else InputFrame.make(Vector2.ZERO)


func _orbit(at: Vector3, dog: Vector3, r: float, way: float, bits: int) -> InputFrame:
	var out := Vector2(dog.x - at.x, dog.z - at.z)
	if out.length() > r * 2.0:
		return _to(at, dog, bits)
	var n := out.normalized()
	var move := Vector2(-n.y, n.x) * way + n * (r - out.length()) * 2.0
	return InputFrame.make(move.normalized(), bits)


## Straight there, or past the column in between.
func _to(at: Vector3, from: Vector3, bits: int) -> InputFrame:
	var way := Vector2(at.x - from.x, at.z - from.z)
	var far := way.length()
	way = way.normalized()
	for s in _columns:
		var to := Vector2(s.center.x - from.x, s.center.z - from.z)
		var side := way.cross(to)
		var clear := s.radius() + DogSim.RADIUS + 0.1
		if to.dot(way) > 0.0 and to.length() < minf(far, 1.6) and absf(side) < clear:
			way = way.rotated(-signf(side) * 1.1)
			break
	return InputFrame.make(way, bits)


static func _far(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
