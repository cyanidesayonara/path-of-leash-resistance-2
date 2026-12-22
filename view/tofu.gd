class_name Tofu
extends Node3D
## Tofu the cat got out again (PoLR 1's runaway). She turns up on one bench
## in every barri: watches the dogs go by, washes when nobody is near, and
## flattens her ears when one comes too close, but does not move. A cameo: drawing only, no sim.

const SCALE := 1.15
const SEAT := 0.46  # m above a bench's foot
const SEE := 9.0  # m, how near a dog must be for her to watch it
const TOO_NEAR := 2.2  # m, where her ears go back
const BEHIND := 2.4  # rad
const TURN := 5.0  # 1/s
const WASH_EVERY := 11.0  # s
const WASH_FOR := 4.5
const PLACE_SEED := 20261221

var body: CatBody
var perched := false
var _time := 0.0
var _gaze := Vector2.ZERO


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
	_time += dt
	var near := INF
	var at := Vector3.ZERO
	for d in dogs:
		var to := to_local(d) if is_inside_tree() else transform.affine_inverse() * d
		if to.length() < near:
			near = to.length()
			at = to
	var want := Vector2.ZERO
	if near < SEE:
		want = Vector2(atan2(-at.x, -at.z), atan2(at.y - 0.1, Vector2(at.x, at.z).length()))
		if absf(want.x) > BEHIND:  # not worth turning round for
			want = Vector2.ZERO
	_gaze = _gaze.lerp(want, 1.0 - exp(-TURN * dt))
	body.gaze = _gaze
	var bath := near >= SEE and fposmod(_time, WASH_EVERY) < WASH_FOR
	body.wash = move_toward(body.wash, 1.0 if bath else 0.0, dt * 2.5)
	body.wary = move_toward(body.wary, 1.0 if near < TOO_NEAR else 0.0, dt * 4.0)
	body.tick(dt)
