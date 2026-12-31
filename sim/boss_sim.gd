class_name BossSim
extends RefCounted
## What every boss shares (docs/specs/bosses.md): where it is, how worn it
## is, what it has cost each phone, and what the world asks of it each step.
## Nothing here takes luck: the same walk meets the same boss.

var pos := Vector3.ZERO
var facing := Vector3.BACK
var timer := 0.0
var wear := 0
## Whom it is after, and holds while it holds anyone.
var prey := 0
## Per pair: what it has cost the phone.
var hits := PackedInt32Array()
## Its leg among the leash's obstacles while one can be wound on it, or -1.
var _leg := -1


## Wear that ends part one, and part two.
func parts() -> Array[int]:
	return [3, 5]


## Worn as it is when `p`, 1 to 3, begins.
func start_at(p: int) -> void:
	wear = parts()[clampi(p, 2, 3) - 2] if p > 1 else 0


## 1 to 3.
func part() -> int:
	return 1 + int(wear >= parts()[0]) + int(wear >= parts()[1])


func parts_done() -> int:
	return 3 if settled() else part() - 1


func settled() -> bool:
	return false


## Whether it has pair i's human off their own feet.
func holds(_i: int) -> bool:
	return false


## Whether the humans have stopped to film it: the one time they look up.
func filmed() -> bool:
	return false


## Whether pair i's human is sliding on what it has put down, and how much.
func slides(_i: int) -> bool:
	return false


func slip(_i: int) -> float:
	return 0.0


## Its own say in where everyone starts, once the mission has put them there.
func place(_world: SimWorld) -> void:
	pass


## How far its telegraph has run, 0 to 1; 0 when there is none.
func warning() -> float:
	return 0.0


func step(_world: SimWorld, _dt: float) -> void:
	pass


## Puts a held human back where it has them: the leash's cap sets a body
## on its floor.
func carry(_human: HumanSim) -> void:
	pass


## Appends what of it the leash lies against, as CrowdSim.append_bodies.
func append_bodies(_out: Array[Vector4]) -> void:
	pass


## Where to look, as HazardSim.for_camera: Vector4(x, y, z, seconds).
func for_camera() -> Array[Vector4]:
	return []


## Where a Super Whirl's soft magnetism may aim (Vector3.INF when unhittable).
func spin_target() -> Vector3:
	return Vector3.INF


## Hit by a Super Whirl spinning human (docs/specs/whirl.md). True when it landed.
func hit_by_spin(from: Vector3, reach: float = WhirlSim.SUPER_HIT_RADIUS) -> bool:
	if not spin_target().is_finite():
		return false
	var cap := reach + _spin_body_radius()
	for p in _spin_points():
		if absf(from.y - p.y) <= 1.8 and Vector2(from.x - p.x, from.z - p.z).length() <= cap:
			_worn(part())
			return true
	return false


func _spin_points() -> Array[Vector3]:
	var t := spin_target()
	return [t] if t.is_finite() else ([] as Array[Vector3])


func _spin_body_radius() -> float:
	return 0.0


func _worn(_in_part: int) -> void:
	pass


## Takes its leg out of the leash's way, when it is settled or gone.
func leave(world: SimWorld) -> void:
	if _leg >= 0:
		world.rope_obstacles.clear_post(_leg)
	_leg = -1


func write_state(out: StreamPeerBuffer) -> void:
	for v: Vector3 in [pos, facing]:
		out.put_double(v.x)
		out.put_double(v.y)
		out.put_double(v.z)
	out.put_double(timer)
	for n: int in [wear, prey, _leg]:
		out.put_32(n)
	for h in hits:
		out.put_32(h)


## The walk goes round and round until the boss is settled; the last two
## points of the route lead home.
func _pace(world: SimWorld) -> void:
	for h in world.humans:
		if h.route.size() > 2 and h.next >= h.route.size() - 2:
			h.next = 0
			h.arrived = false


## Bowls dog d `by` meters away from `from`.
static func _knock(d: DogSim, from: Vector3, by: float, grid: SolidGrid) -> void:
	var away := Vector3(d.position.x - from.x, 0.0, d.position.z - from.z)
	away = away.normalized() if away.length() > 0.05 else Vector3.BACK
	d.position += away * by
	d.velocity = Vector3.ZERO
	d.collide(grid)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
