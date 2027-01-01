class_name DogSim
extends RefCounted
## The dog's body on the ground plane: intent in, motion out. Constants are
## PoLR 1's settled feel (entities/dog.gd), converted at 68 px = 1 m.

const SPEED := 4.85  # m/s (330 px/s)
const ACCEL := 35.3  # m/s^2 (2400 px/s^2)
const TURBO_MULT := 1.7
const TURBO_ACCEL := 47.1  # m/s^2 (3200 px/s^2)
## A dog that runs (DogKind): her full gallop is this much over a sprint,
## after this long at it, and planted she slides to a stop at this rate.
const GALLOP_MULT := 1.35
const GALLOP_TIME := 0.9  # s
const SKID := 14.0  # m/s^2
## A gallop this full brings the human along at the end of the leash.
const GALLOP_HAULS := 0.85
const RADIUS := 0.3  # m, the body's collision circle
const HEIGHT := 0.55  # m, for which solids the body overlaps
const COLLAR_HEIGHT := 0.35  # m above the feet, where the leash clips on

var position := Vector3.ZERO
var velocity := Vector3.ZERO
var facing := Vector3.FORWARD
var planted := false
## Held dog business (DogBusiness): she does not walk, but does not brace.
var busy := false
## Sniff held this tick, wherever she is: for the view alone, unhashed.
var sniffing := false
## Her body, where it is not Millie's (DogKind).
var kind := DogKind.PLAIN
var pace := 1.0
var holds := false
var heft := 1.0
var radius := RADIUS
var ducks := false
var runs := false
## How much of her gallop she has, 0 to 1.
var gallop := 0.0
var herds := false
var leaps := false
## How fast she digs, over 1 anywhere (Digging): how far along this hole is
## and how often the dirt has flown.
var digs := 1.0
var dug := 0.0
var throws := 0
## Everyone stops for her (CrowdMinds).
var loved := false
## Mark is a bark where there is nothing to mark (Barking): Mark held last
## tick, until the next bark, and how many so far.
var barks := false
var mouthing := false
var breath := 0.0
var woofs := 0
## In the air (DogLeap): time to go, of how long, and the floor beneath her.
var air_left := 0.0
var air_time := 0.0
var air_floor := 0.0
## How deep in the sea she is (SwimSea): 0 dry, 1 afloat.
var water := 0.0
## Downward speed (m/s) while dropping off a ledge; 0 on solid footing.
var fall_vel := 0.0
## Speed multiplier from a Good Dog or Heroic Save beat (HumanMoodSim).
var boost := 1.0


func step(intent: InputFrame, dt: float) -> void:
	sniffing = false
	if air_left > 0.0:
		air_left = maxf(0.0, air_left - dt)
		planted = false
		busy = false
		position += velocity * dt
		return
	planted = intent.held(InputFrame.Act.PLANT) and water < SwimSea.DEEP
	if planted:
		gallop = 0.0
		velocity = velocity.move_toward(Vector3.ZERO, SKID * dt) if runs else Vector3.ZERO
		position += velocity * dt
		return
	busy = intent.buttons & DogBusiness.BUTTONS != 0
	sniffing = intent.held(InputFrame.Act.SNIFF)
	var sprint := intent.held(InputFrame.Act.SPRINT)
	var top := SPEED * pace * boost * (TURBO_MULT if sprint else 1.0)
	if water > 0.0:
		top *= lerpf(1.0, SwimSea.DOG_PACE, water)
	if runs:
		top *= _gather(sprint and not busy, intent.move, dt)
	var accel := pace * (TURBO_ACCEL if sprint else ACCEL)
	var want := Vector3.ZERO if busy else Vector3(intent.move.x, 0.0, intent.move.y) * top
	velocity = velocity.move_toward(want, accel * dt)
	position += velocity * dt
	if velocity.length_squared() > 0.01:
		facing = velocity.normalized()


## Her gallop grows while she sprints straight on, goes at a turn or a walk,
## and says how much faster it makes her.
func _gather(sprint: bool, move: Vector2, dt: float) -> float:
	var flat := Vector2(velocity.x, velocity.z)
	var straight := flat.length() > SPEED and flat.normalized().dot(move.normalized()) > 0.8
	gallop = minf(1.0, gallop + dt / GALLOP_TIME) if sprint and straight else 0.0
	return 1.0 + (GALLOP_MULT - 1.0) * gallop


## Planted, and of a kind nothing on a leash can move.
func immovable() -> bool:
	return holds and planted


## Where the leash clips on: above her centre (docs/specs/rope.md, Height).
func collar() -> Vector3:
	return position + Vector3(0.0, COLLAR_HEIGHT, 0.0)


## Where she stands, or would if she came straight down: what a camera
## follows, or it would leap with her.
func footing() -> Vector3:
	return Vector3(position.x, air_floor, position.z) if air_left > 0.0 else position


## Pushes the body out of blocking solids, stands it on the floor, and drops
## the part of its velocity that ran into a wall.
func collide(grid: SolidGrid, dt := 0.0) -> void:
	if air_left > 0.0:
		_fly(grid)
		return
	if dt > 0.0:
		var slide := Collide.slide_near(grid, position)
		if slide != Vector3.ZERO:
			position += slide * dt
	var fixed := Collide.push_out_near(grid, position, radius, HEIGHT, ducks)
	fixed = grid.keep_in(fixed, radius)
	var push := fixed - position
	if push.length_squared() > 0.0:
		var n := push.normalized()
		var into := velocity.dot(n)
		if into < 0.0:
			velocity -= n * into
	position = fixed
	var floor_h := Collide.floor_near(grid, position, position.y)
	if floor_h < position.y - Collide.STEP_UP:
		if dt > 0.0:
			fall_vel += RopeSim.GRAVITY * dt
			position.y = maxf(floor_h, position.y - fall_vel * dt)
			if position.y <= floor_h:
				fall_vel = 0.0
	else:
		position.y = floor_h
		fall_vel = 0.0
	if grid.sea != null:
		position = grid.sea.hold(position, radius)
		position.y = grid.sea.stand(position, SwimSea.DOG_DRAUGHT)
		water = grid.sea.depth(position, SwimSea.DOG_DRAUGHT)


## In the air only what she could not have cleared stops her.
func _fly(grid: SolidGrid) -> void:
	position.y = air_floor
	position = Collide.push_out_near(
		grid, position, radius, HEIGHT, false, air_floor + DogLeap.CLEARS
	)
	position = grid.keep_in(position, radius)
	air_floor = Collide.floor_near(grid, position, air_floor)
	if grid.sea != null:
		var low := Vector3(position.x, air_floor, position.z)
		air_floor = grid.sea.stand(low, SwimSea.DOG_DRAUGHT)
	position.y = air_floor + DogLeap.height(air_left, air_time)


func write_state(out: StreamPeerBuffer) -> void:
	for v: Vector3 in [position, velocity, facing]:
		out.put_double(v.x)
		out.put_double(v.y)
		out.put_double(v.z)
	out.put_u8(1 if planted else 0)
	out.put_u8(1 if busy else 0)
	if DogKind.differs(kind):
		out.put_utf8_string(kind)
	if runs:
		out.put_double(gallop)
	if digs > 1.0:
		out.put_double(dug)
		out.put_32(throws)
	if barks or mouthing or breath > 0.0 or woofs > 0:
		out.put_u8(1 if mouthing else 0)
		out.put_double(breath)
		out.put_32(woofs)
	if water > 0.0:
		out.put_double(water)
	if air_left > 0.0:
		out.put_double(air_left)
		out.put_double(air_time)
		out.put_double(air_floor)
	if fall_vel != 0.0:
		out.put_double(fall_vel)
	if boost != 1.0:
		out.put_double(boost)
