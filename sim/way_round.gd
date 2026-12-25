class_name WayRound
extends RefCounted
## A human pulled round a building forgets the corner they were pulled past
## (docs/specs/human-autopilot.md): when a wall hides the point they are
## walking to, they have stood stuck at it for a while and they can see one a
## little further on, they go there. Without it they walked into the wall for
## good, back to a corner behind it. Only when stuck, or when all there was
## to do is done and the corner long out of sight: one led off on business comes
## back to the route, and skipping a corner cut the Volta's loop in half.

const EVERY := 60  # ticks between looks
const STUCK := 8  # looks in a row, the wall in the way and nowhere got
const GOT := 1.5  # m from where they were, they are getting somewhere: a wall is paced along
const DESPERATE := 24  # looks in a row, then a way with a post in it will do
const LOST := 40  # looks in a row without a sight of it, then done means homeward
const AHEAD := 6  # points on, at most: from the top of a hill it is a long way back
const LONG := 3.0  # m, half a wall's length at least: a bench hides nothing
const TALL := 0.6  # m over their feet: a parapet is 0.9
const SHORT := 1.2  # m, the same for a piece of one over their head, HIGH
const HIGH := 2.0  # m
const WIDE := HumanSim.RADIUS * 0.9  # m either side of the line they would walk
const ROOMY := 1.0  # m, the same past a post: they weave, and look at a phone

var walls: Array[Solid] = []
## All a body would walk into, posts too: nobody is sent at a lamppost.
var posts: Array[Solid] = []
## Floors over other floors: a point on the other one is out of sight.
var decks: Array[Solid] = []
## Per human, looks spent stuck and where. Follows from where they have been,
## so it is left out of the state hash.
var _looks: Dictionary[HumanSim, int] = {}
var _at: Dictionary[HumanSim, Vector3] = {}
var _unseen: Dictionary[HumanSim, int] = {}


func _init(grid: SolidGrid) -> void:
	for i in grid.solids.size():
		var s := grid.solids[i]
		if s.kind.id == "deck":
			decks.append(s)
		if grid.blocker[i] == 1:
			posts.append(s)
		var span := maxf(s.half.x, s.half.z)
		if grid.blocker[i] == 1 and span >= (SHORT if s.half.y * 2.0 >= HIGH else LONG):
			walls.append(s)


func step(human: HumanSim, tick: int, done := false) -> void:
	if tick % EVERY != 0 or human.arrived or human.paused:
		return
	var was: Vector3 = _at.get(human, Vector3.INF)
	var moved := was.distance_to(human.position) > GOT if was < Vector3.INF else true
	var seen := clear(human.position, human.route[human.next])
	_unseen[human] = 0 if seen else _unseen.get(human, 0) + 1
	if moved or seen:
		_at[human] = human.position
		_looks[human] = 0
	else:
		_looks[human] += 1
	var homeward := done and _unseen[human] >= LOST
	if seen or (_looks[human] < STUCK and not homeward):
		return
	# led off early and far, the nearest corner in sight can be many further on
	var to := human.route.size()
	if _looks[human] < LOST:
		to = mini(human.next + AHEAD + 1, to)
	for k in range(human.next + 1, to):
		if clear(human.position, human.route[k], _looks[human] < DESPERATE):
			human.next = k
			_unseen[human] = 0
			return
	if _looks[human] < LOST:
		return
	# nothing further on, so back to the last corner in sight: up on a rock
	# they were led to, with the rest of the way below it
	for k in range(human.next - 1, -1, -1):
		if clear(human.position, human.route[k]):
			human.next = k
			_unseen[human] = 0
			return


## Whether no wall stands across the straight way from `a` to `b`, nor a floor
## between the two; with `strict`, nor any post.
func clear(a: Vector3, b: Vector3, strict := false) -> bool:
	for s in decks:
		if (a.y < s.bottom()) != (b.y < s.bottom()) and _crosses(s, a, b, 0.0):
			return false
	for s in posts if strict else walls:
		if (
			s.top() > a.y + TALL
			and s.bottom() < a.y + TALL
			and _crosses(s, a, b, ROOMY if strict else WIDE)
		):
			return false
	return true


## The slab test in the wall's own frame.
static func _crosses(s: Solid, a: Vector3, b: Vector3, wide: float) -> bool:
	var from := Collide._local(s, a)
	var way := Collide._local(s, b) - from
	var half := Vector2(s.half.x + wide, s.half.z + wide)
	var enter := 0.0
	var leave := 1.0
	for axis in 2:
		if absf(way[axis]) < 1e-9:
			if absf(from[axis]) >= half[axis]:
				return false
			continue
		var t0 := (-half[axis] - from[axis]) / way[axis]
		var t1 := (half[axis] - from[axis]) / way[axis]
		enter = maxf(enter, minf(t0, t1))
		leave = minf(leave, maxf(t0, t1))
	return enter < leave
