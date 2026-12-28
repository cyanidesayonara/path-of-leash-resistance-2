class_name LongBody
extends RefCounted
## A body too long to turn at once: whatever its front has been through, the
## rest of it goes through as well, step for step (DracSim).

const STEP := 0.08  # m between the places it remembers

## Its joints, front first.
var spine := PackedVector3Array()
## Meters from one joint to the next.
var gap := 0.4
## Where the front has been, oldest first.
var _been := PackedVector3Array()


## Laid out straight behind `front`, towards `back`.
func _init(joints: int, p_gap: float, front: Vector3, back: Vector3) -> void:
	gap = p_gap
	spine.resize(joints)
	for k in range(ceili(joints * gap / STEP), 0, -1):
		_been.append(front + back * (k * STEP))
	follow(front)


## The front is at `at` now.
func trace(at: Vector3) -> void:
	if _been[-1].distance_to(at) > STEP:
		_been.append(at)


## Draws the joints in after it.
func follow(at: Vector3) -> void:
	spine[0] = at
	var k := 1
	var last := at
	var left := gap
	var i := _been.size() - 1
	while k < spine.size() and i >= 0:
		var far := last.distance_to(_been[i])
		if far >= left:
			last = last.move_toward(_been[i], left)
			spine[k] = last
			k += 1
			left = gap
		else:
			left -= far
			last = _been[i]
			i -= 1
	while k < spine.size():
		spine[k] = last
		k += 1
	if i > 40:
		_been = _been.slice(i - 8)


## Every height it remembers, through `to`.
func settle(to: Callable) -> void:
	for k in _been.size():
		_been[k].y = to.call(_been[k].y)


## Turns of it round p, over the ground.
func wound(p: Vector3) -> float:
	var total := 0.0
	for k in spine.size() - 1:
		var a := spine[k]
		var b := spine[k + 1]
		total += SimMath.turn(a.x - p.x, a.z - p.z, b.x - p.x, b.z - p.z)
	return total / TAU


func write_state(out: StreamPeerBuffer) -> void:
	for list: PackedVector3Array in [spine, _been]:
		out.put_32(list.size())
		for p in list:
			out.put_double(p.x)
			out.put_double(p.y)
			out.put_double(p.z)
