class_name DogSim
extends RefCounted
## The dog's body on the ground plane: intent in, motion out. Constants are
## PoLR 1's settled feel (entities/dog.gd), converted at 68 px = 1 m.

const SPEED := 4.85  # m/s (330 px/s)
const ACCEL := 35.3  # m/s^2 (2400 px/s^2)
const TURBO_MULT := 1.7
const TURBO_ACCEL := 47.1  # m/s^2 (3200 px/s^2)
const RADIUS := 0.3  # m, the body's collision circle
const HEIGHT := 0.55  # m, for which solids the body overlaps
const COLLAR_HEIGHT := 0.35  # m above the feet, where the leash clips on

var position := Vector3.ZERO
var velocity := Vector3.ZERO
var facing := Vector3.FORWARD
var planted := false
## Whether she walked the way the player steered her this step: the stick
## held, not planted or busy, and her own motion along it (a Llista area is
## reached by walking in, not by being dragged; docs/specs/llista.md). Not
## in the hash: it follows from this step's input and state.
var steering := false
## Held dog business (DogBusiness): she does not walk, but does not brace.
var busy := false


func step(intent: InputFrame, dt: float) -> void:
	steering = false
	planted = intent.held(InputFrame.Act.PLANT)
	if planted:
		velocity = Vector3.ZERO
		return
	busy = intent.buttons & DogBusiness.BUTTONS != 0
	var sprint := intent.held(InputFrame.Act.SPRINT)
	var top := SPEED * (TURBO_MULT if sprint else 1.0)
	var accel := TURBO_ACCEL if sprint else ACCEL
	var want := Vector3.ZERO if busy else Vector3(intent.move.x, 0.0, intent.move.y) * top
	velocity = velocity.move_toward(want, accel * dt)
	steering = want != Vector3.ZERO and velocity.dot(want) > 0.0
	position += velocity * dt
	if velocity.length_squared() > 0.01:
		facing = velocity.normalized()


## Where the leash clips on: above her centre (docs/specs/rope.md, Height).
func collar() -> Vector3:
	return position + Vector3(0.0, COLLAR_HEIGHT, 0.0)


## Pushes the body out of blocking solids, stands it on the floor, and drops
## the part of its velocity that ran into a wall.
func collide(grid: SolidGrid) -> void:
	var fixed := Collide.push_out_near(grid, position, RADIUS, HEIGHT)
	var push := fixed - position
	if push.length_squared() > 0.0:
		var n := push.normalized()
		var into := velocity.dot(n)
		if into < 0.0:
			velocity -= n * into
	position = fixed
	position.y = Collide.floor_near(grid, position, position.y)


func write_state(out: StreamPeerBuffer) -> void:
	for v: Vector3 in [position, velocity, facing]:
		out.put_double(v.x)
		out.put_double(v.y)
		out.put_double(v.z)
	out.put_u8(1 if planted else 0)
	out.put_u8(1 if busy else 0)
