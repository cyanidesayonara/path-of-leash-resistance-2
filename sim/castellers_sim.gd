class_name CastellersSim
extends RefCounted
## Castellers human tower set piece (PoLR 1 catalogue #3, backlog 35):
## cycles through PINYA -> CLIMB -> CROWN (enxaneta raises hand) -> DESCENT.
## Planting paws near the tower during CROWN earns "Equilibri!"; charging the
## pinya during CLIMB/CROWN makes the tower wobble. Pure sim, zero nodes.

enum Phase { PINYA, CLIMB, CROWN, DESCENT }

const PINYA_TIME := 3.5  # s
const CLIMB_TIME := 4.5  # s
const CROWN_TIME := 3.0  # s
const DESCENT_TIME := 2.5  # s
const EQUILIBRI_RANGE := 6.5  # m
const BUMP_RANGE := 2.2  # m
const BUMP_SPEED := 2.5  # m/s
const WOBBLE_DAMP := 2.2  # 1/s

var origin := Vector3.ZERO
var phase: Phase = Phase.PINYA
var timer := PINYA_TIME
## Tower build height progress [0..1] across CLIMB/CROWN/DESCENT.
var progress := 0.0
var wobble := 0.0
var wobbles := 0
var equilibri := 0
var _crowned_equilibri := false
var _bump_cd := 0.0


func _init(p_origin: Vector3) -> void:
	origin = p_origin


static func spot_of(layout: Layout) -> Array[Vector3]:
	if layout.anchors.has("castellers_0"):
		return [layout.anchor("castellers_0")]
	return []


func step(dogs: Array[DogSim], dt: float) -> void:
	_bump_cd = maxf(0.0, _bump_cd - dt)
	wobble = maxf(0.0, wobble - WOBBLE_DAMP * dt)
	timer -= dt
	if timer <= 0.0:
		_advance_phase()
	match phase:
		Phase.PINYA:
			progress = 0.0
		Phase.CLIMB:
			progress = clampf(1.0 - timer / CLIMB_TIME, 0.0, 1.0)
		Phase.CROWN:
			progress = 1.0
		Phase.DESCENT:
			progress = clampf(timer / DESCENT_TIME, 0.0, 1.0)
	for d in dogs:
		var dist := Vector2(d.position.x - origin.x, d.position.z - origin.z).length()
		var spd := Vector2(d.velocity.x, d.velocity.z).length()
		if (
			phase == Phase.CROWN
			and not _crowned_equilibri
			and d.planted
			and dist <= EQUILIBRI_RANGE
		):
			equilibri += 1
			_crowned_equilibri = true
		if (
			(phase == Phase.CLIMB or phase == Phase.CROWN)
			and _bump_cd <= 0.0
			and dist <= BUMP_RANGE
			and spd >= BUMP_SPEED
		):
			wobble = 1.0
			wobbles += 1
			_bump_cd = 2.0


func write_state(out: StreamPeerBuffer) -> void:
	out.put_u8(phase)
	out.put_double(timer)
	out.put_double(progress)
	out.put_double(wobble)
	out.put_32(wobbles)
	out.put_32(equilibri)
	out.put_u8(1 if _crowned_equilibri else 0)
	out.put_double(_bump_cd)


func _advance_phase() -> void:
	match phase:
		Phase.PINYA:
			phase = Phase.CLIMB
			timer = CLIMB_TIME
		Phase.CLIMB:
			phase = Phase.CROWN
			timer = CROWN_TIME
			_crowned_equilibri = false
		Phase.CROWN:
			phase = Phase.DESCENT
			timer = DESCENT_TIME
		Phase.DESCENT:
			phase = Phase.PINYA
			timer = PINYA_TIME
