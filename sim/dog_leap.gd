class_name DogLeap
extends RefCounted
## Duna's leap (docs/specs/dog-traits.md): sprinting at a low thing she goes
## over it instead of stopping. Looked for on the ground, decided at
## take-off, and not steered after it. The leash is not lifted out of the
## world: its end rises with her collar and the rest meets the thing as ever.

## The highest top she clears, above her feet: a bench's back, a bollard, a
## handrail. A bin (1.0 m) is not a jump.
const CLEARS := 0.92  # m
## How far ahead of her she takes off for it.
const TAKE_OFF := 0.7  # m
const SPEED := 6.4  # m/s along the ground
## The longest leap: a bench end to end, not a fountain.
const FARTHEST := 3.6  # m
const LAND_PAST := 0.2  # m beyond the first clear spot
const PEAK := 1.05  # m, over whatever it is
const LOOK := 0.1  # m between the spots looked at
const CLEAR := 0
const LOW := 1
const WALL := 2

static var _near := PackedInt32Array()


## Takes off if `dog`, sprinting where `intent` points, has something to
## clear and somewhere to land within `reach` of `hand`: she knows how long
## her leash is.
static func try(
	dog: DogSim, intent: InputFrame, grid: SolidGrid, hand: Vector3, reach: float
) -> void:
	if not dog.leaps or dog.air_left > 0.0 or intent.move.length_squared() < 0.25:
		return
	var bars := InputFrame.Act.PLANT | DogBusiness.BUTTONS
	if intent.buttons & bars != 0 or not intent.held(InputFrame.Act.SPRINT):
		return
	var flat := intent.move.normalized()
	var way := Vector3(flat.x, 0.0, flat.y)
	var far := landing(dog, way, grid)
	if far <= 0.0:
		return
	var at := dog.position + way * far
	if Vector2(at.x - hand.x, at.z - hand.z).length() > reach:
		return
	dog.velocity = way * SPEED
	dog.facing = way
	dog.air_time = far / SPEED
	dog.air_left = dog.air_time
	dog.air_floor = dog.position.y


## How far along `way` she comes down past what is in front of her; 0 when
## there is nothing to clear, or a wall, or nowhere to land.
static func landing(dog: DogSim, way: Vector3, grid: SolidGrid) -> float:
	var over := false
	for k in range(1, roundi(FARTHEST / LOOK) + 1):
		var d := k * LOOK
		var there := what(grid, dog.position + way * d, dog.radius)
		if there == WALL:
			return 0.0
		if there == LOW:
			over = true
		elif over:
			var past := d + LAND_PAST
			return past if what(grid, dog.position + way * past, dog.radius) == CLEAR else 0.0
		elif d >= TAKE_OFF:
			return 0.0
	return 0.0


## What a body of `radius` standing at `p` would be in: CLEAR, LOW or WALL.
static func what(grid: SolidGrid, p: Vector3, radius: float) -> int:
	grid.near(p.x, p.z, 0.0, radius, _near)
	var most := CLEAR
	for i in _near:
		if grid.blocker[i] == 0 or grid.top[i] <= p.y + Collide.STEP_UP:
			continue
		if grid.bottom[i] >= p.y + DogSim.HEIGHT or Collide.gap(grid.solids[i], p) >= radius:
			continue
		most = maxi(most, LOW if clears(grid.solids[i], p.y) else WALL)
	return most


## Whether she can clear `s` from feet at `y`. What fences the map's edges
## (a kind with a thickness) she respects, however low.
static func clears(s: Solid, y: float) -> bool:
	return s.top() <= y + CLEARS and s.kind.thickness <= 0.0


## How high she is with `left` of a leap of `time` to go.
static func height(left: float, time: float) -> float:
	if time <= 0.0:
		return 0.0
	var u := 1.0 - left / time
	return PEAK * 4.0 * u * (1.0 - u)
