class_name Tofu
extends Node3D
## Tofu the cat got out again (PoLR 1's runaway). She turns up on one bench
## in every barri, curled up asleep. A dog coming near wakes her: she watches
## it go by, head first and the rest of her only when she must, flattens her
## ears when it comes too close, washes once it has gone, and goes back to
## sleep. She never leaves. A cameo: drawing only, no sim.

const SCALE := 1.15
const SEAT := 0.46  # m above a bench's foot
const SEE := 9.0  # m, how near a dog must be for her to watch it
const TOO_NEAR := 2.2  # m, where her ears go back
const PATIENCE := 0.5  # s of that before she hisses
const HISS := Vector2(1.1, 3.0)  # s it lasts, and from one to the next
const BEHIND := 2.4  # rad
const WAKE := 6.0  # m, how near a dog wakes her
const TURN := 5.0  # 1/s
const NECK := 0.8  # rad, what her head does before the rest of her follows
const SWIVEL := 1.1  # rad, the most the rest does: her tail has a backrest
const WASH_AFTER := 1.5  # s, once nobody is near
const WASH_FOR := 5.0
const SLEEP_AFTER := 9.0
const PLACE_SEED := 20261221

var body: CatBody
var perched := false
var _alone := SLEEP_AFTER  # s since a dog was near
var _bothered := 0.0  # s somebody has been too near
var _gaze := Vector2.ZERO
var _facing := 0.0  # rad, where the rest of her has turned


## Sits her on one of `layout`'s benches, the same one every time.
func bind(layout: Layout) -> void:
	var seat := _bench(layout.solids)
	perched = seat != null
	visible = perched
	if not perched:
		return
	if body != null:
		body.free()
	body = CatBody.new()
	body.scale = Vector3.ONE * SCALE
	body.asleep = 1.0
	add_child(body)
	# toward one end of the seat, her back to the backrest
	var along := Vector3(seat.half.x * 0.45, SEAT - seat.half.y, seat.half.z * 0.2)
	transform = (
		Transform3D(Basis(Vector3.UP, seat.yaw), seat.center)
		* Transform3D(Basis(Vector3.UP, PI), along)
	)


static func _bench(solids: Array[Solid]) -> Solid:
	var benches: Array[Solid] = []
	for s in solids:
		if s.kind.id == "bench":
			benches.append(s)
	if benches.is_empty():
		return null
	return benches[(PLACE_SEED + solids.size()) % benches.size()]


## Where she sits among `solids`, INF when there is no bench for her.
static func seat_in(solids: Array[Solid]) -> Vector3:
	var seat := _bench(solids)
	return seat.center if seat != null else Vector3.INF


func update(dt: float, dogs: PackedVector3Array) -> void:
	if not perched:
		return
	var near := INF
	var at := Vector3.ZERO
	for d in dogs:
		var to := to_local(d) if is_inside_tree() else transform.affine_inverse() * d
		if to.length() < near:
			near = to.length()
			at = to
	var seen := near < (WAKE if _alone >= SLEEP_AFTER else SEE)
	_alone = 0.0 if seen else _alone + dt
	var want := Vector2.ZERO
	if seen:
		want = Vector2(atan2(-at.x, -at.z), atan2(at.y - 0.1, Vector2(at.x, at.z).length()))
		if absf(want.x) > BEHIND:  # not worth turning round for
			want = Vector2.ZERO
	var k := 1.0 - exp(-TURN * dt)
	if absf(want.x - _facing) > NECK or not seen:
		_facing = lerpf(_facing, clampf(want.x, -SWIVEL, SWIVEL), k * 0.4)
	body.rotation.y = _facing
	_gaze = _gaze.lerp(Vector2(want.x - _facing, want.y), k)
	body.gaze = _gaze
	var bath := _alone > WASH_AFTER and _alone < WASH_AFTER + WASH_FOR
	body.wash = move_toward(body.wash, 1.0 if bath else 0.0, dt * 2.5)
	body.wary = move_toward(body.wary, 1.0 if near < TOO_NEAR else 0.0, dt * 4.0)
	# too near for too long, and she says so
	_bothered = _bothered + dt if near < TOO_NEAR else 0.0
	var says := _bothered > PATIENCE and fposmod(_bothered - PATIENCE, HISS.y) < HISS.x
	body.hiss = move_toward(body.hiss, 1.0 if says else 0.0, dt * 7.0)
	# falls asleep slowly and wakes at once
	var sleeps := _alone >= SLEEP_AFTER
	body.asleep = move_toward(body.asleep, 1.0 if sleeps else 0.0, dt * (0.7 if sleeps else 3.0))
	body.tick(dt)
