class_name WayRound
extends RefCounted
## A human pulled round a building forgets the corner they were pulled past
## (docs/specs/human-autopilot.md): when a wall hides the point they are
## walking to and they can see one a little further on, they go there.
## Without it they walked into the wall for good, back to a corner behind it.

const EVERY := 60  # ticks between looks
const AHEAD := 3  # points on, at most
const LONG := 3.0  # m, half a wall's length at least: a bench hides nothing
const TALL := 0.9  # m over their feet
const WIDE := HumanSim.RADIUS * 0.9  # m either side of the line they would walk

var walls: Array[Solid] = []


func _init(grid: SolidGrid) -> void:
	for i in grid.solids.size():
		var s := grid.solids[i]
		if grid.blocker[i] == 1 and maxf(s.half.x, s.half.z) >= LONG:
			walls.append(s)


func step(human: HumanSim, tick: int) -> void:
	if tick % EVERY != 0 or human.arrived or human.paused:
		return
	if clear(human.position, human.route[human.next]):
		return
	for k in range(human.next + 1, mini(human.next + AHEAD + 1, human.route.size())):
		if clear(human.position, human.route[k]):
			human.next = k
			return


## Whether no wall stands across the straight way from `a` to `b`.
func clear(a: Vector3, b: Vector3) -> bool:
	for s in walls:
		if s.top() > a.y + TALL and s.bottom() < a.y + TALL and _crosses(s, a, b):
			return false
	return true


## The slab test in the wall's own frame.
static func _crosses(s: Solid, a: Vector3, b: Vector3) -> bool:
	var from := Collide._local(s, a)
	var way := Collide._local(s, b) - from
	var half := Vector2(s.half.x + WIDE, s.half.z + WIDE)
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
