class_name FallenSeat
extends RefCounted
## Where a fallen human is drawn sitting (docs/specs/human-autopilot.md,
## rule 3): the seat clear of walls and poles, the legs stretched the way
## they face if there is room, else the nearest way that has it. The sim
## never reads it. Santtu flung a human at a wall and found them half in it.

## The seat with its elbows, and how far the feet reach from its middle.
const SEAT := 0.46  # m
const FEET := 0.86  # m
const LEGS := 0.27  # m, half their width with the shoes
const HEIGHT := 0.9  # m
const TRIES := 16
const SAMPLES := 5
## Solids this near are looked at, until they have moved this far.
const AROUND := 2.0  # m
const MOVED := 0.5  # m
const EASE := 12.0  # 1/s

## Eased: how far round they are turned (rad) and shifted from where they fell.
var turn := 0.0
var shift := Vector3.ZERO
var _dir := Vector3.ZERO
var _near: Array[Solid] = []
var _looked_at := Vector3.INF


## A frame at `at`, facing `facing`; `down` while they sit there.
func step(grid: SolidGrid, at: Vector3, facing: Vector3, down: bool, dt: float) -> void:
	var to_turn := 0.0
	var to_shift := Vector3.ZERO
	if down:
		if _looked_at == Vector3.INF or at.distance_to(_looked_at) > MOVED:
			_look_round(grid, at)
		var seat := Collide.push_out(_near, at, SEAT, HEIGHT)
		if _dir == Vector3.ZERO or not _fits(seat, _dir):
			_dir = _way(seat, facing)
		to_turn = facing.signed_angle_to(_dir, Vector3.UP)
		to_shift = seat - at
	else:
		_dir = Vector3.ZERO
		_looked_at = Vector3.INF
	var k := 1.0 - exp(-EASE * dt)
	turn = lerp_angle(turn, to_turn, k)
	shift = shift.lerp(to_shift, k)


func _look_round(grid: SolidGrid, at: Vector3) -> void:
	_looked_at = at
	_near.clear()
	for s in grid.solids:
		if s.kind.shape == KindRecord.Shape.GROUND or not s.kind.is_solid():
			continue
		if Collide.gap(s, at) < AROUND + MOVED:
			_near.append(s)


## The first way round from `facing`, side by side, with room for the legs;
## with none, the way with the most.
func _way(seat: Vector3, facing: Vector3) -> Vector3:
	var flat := Vector3(facing.x, 0.0, facing.z)
	flat = flat.normalized() if flat.length_squared() > 1e-6 else Vector3.FORWARD
	var best := flat
	var most := -INF
	for n in TRIES:
		var side := 1.0 if n % 2 == 1 else -1.0
		var dir := flat.rotated(Vector3.UP, side * TAU * ceilf(n / 2.0) / TRIES)
		var room := _room(seat, dir)
		if room >= LEGS:
			return dir
		if room > most:
			most = room
			best = dir
	return best


func _fits(seat: Vector3, dir: Vector3) -> bool:
	return _room(seat, dir) >= LEGS


## The least gap from the legs' middle line to anything at their height.
func _room(seat: Vector3, dir: Vector3) -> float:
	var least := INF
	for s in _near:
		if s.top() <= seat.y + Collide.STEP_UP or s.bottom() >= seat.y + HEIGHT:
			continue
		for i in SAMPLES:
			var along := FEET * (i + 1.0) / SAMPLES - LEGS * (i / (SAMPLES - 1.0))
			least = minf(least, Collide.gap(s, seat + dir * along))
	return least
