class_name HumanStage
extends PickerStage
## The pavement your human stands on while you choose what they look like
## (docs/specs/your-human.md): off their phone for once, and nearer when it
## is the face that is being chosen.

const FROM := 2.75  # rad, facing you a little side on
const EYE := Vector3(0.0, 1.05, 4.9)
const AIM := Vector3(-0.92, 0.84, 0.0)
const NEAR_EYE := Vector3(0.0, 1.5, 2.3)
const NEAR_AIM := Vector3(-0.44, 1.38, 0.0)
const SWAY := 0.5  # rad to each side of FROM
const SWAY_TIME := 7.0  # s
const NEARER := 5.0  # 1/s
const PLEASED := 1.3  # s
const LOOK_AT := Vector3(0.0, 1.35, -3.0)  # past you, more or less

var _human: HumanBody
var _look := {}
var _who := -1
var _close := false
var _near := 0.0
var _tall := 1.0
var _pleased := 0.0
var _time := 0.0


## Dresses the one on the stage; `close` brings the camera to the face.
func present(look: Dictionary, who: int, close: bool) -> void:
	_build()
	if _human == null:
		_human = HumanBody.new()
		_turn.add_child(_human)
		_human.eyes_up = true
		_human.look_at_point = LOOK_AT
		_near = 1.0 if close else 0.0
	_close = close
	if look != _look or who != _who:
		if who != _who:
			_turn.scale = Vector3.ONE * 0.92
		_look = look.duplicate()
		_who = who
		_human.build(look, who)
	advance(0.0)


## They like it, for a moment.
func please() -> void:
	_pleased = PLEASED


func shown() -> HumanBody:
	return _human


func advance(dt: float) -> void:
	if _human == null:
		return
	super(dt)
	_time += dt
	_turn.rotation.y = FROM + sin(_time * TAU / SWAY_TIME) * SWAY
	_near = lerpf(_near, 1.0 if _close else 0.0, 1.0 - exp(-NEARER * dt))
	_tall = lerpf(_tall, _human.tall, 1.0 - exp(-NEARER * dt))
	var high := Vector3(1.0, _tall, 1.0)
	var back := maxf(_tall, 1.0)  # all of them in the picture
	_frame((EYE * back).lerp(NEAR_EYE * high, _near), (AIM * back).lerp(NEAR_AIM * high, _near))
	_pleased = maxf(_pleased - dt, 0.0)
	_human.expression = "grin" if _pleased > 0.0 else "soft"
	_human.tick(dt)
