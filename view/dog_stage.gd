class_name DogStage
extends PickerStage
## The patch of pavement a dog stands on while you choose one
## (docs/specs/dog-picker.md). Each dog is built the first time it is looked
## at and kept.

const FROM := 2.55  # rad, facing you a little side on
const EYE := Vector3(0.0, 0.78, 3.3)
const AIM := Vector3(-0.62, 0.24, 0.0)  # m left of the dog, who stands on the right
const PRANCE := 1.1  # s a picked dog trots on the spot
const PRANCE_SPEED := 2.6
const SHADE := Color("#1d2c52")

var _dogs: Dictionary[String, DogBody] = {}
var _shown := ""
var _known := true
var _known_dogs: Dictionary[String, bool] = {}
var _shadow: StandardMaterial3D
var _prance := 0.0


## Puts breed `id` on the stage, facing you; only the shape of one not met.
func present(id: String, known := true) -> void:
	_build()
	_frame(EYE, AIM)
	if id == _shown and known == _known:
		return
	if not _dogs.has(id):
		var dog := DogBody.new()
		_turn.add_child(dog)
		dog.build(id)
		_dogs[id] = dog
	elif known and not _known_dogs.get(id, true):
		_dogs[id].build(id)
	_known_dogs[id] = known
	_known = known
	if not known:
		_shade(_dogs[id])
	for k in _dogs:
		_dogs[k].visible = k == id
	_shown = id
	_prance = 0.0
	_turn.rotation.y = FROM
	_turn.scale = Vector3.ONE * 0.88
	_dogs[id].tick(0.0)


func _shade(n: Node) -> void:
	if _shadow == null:
		_shadow = StandardMaterial3D.new()
		_shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shadow.albedo_color = SHADE
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).material_override = _shadow
	for c in n.get_children():
		_shade(c)


## She has been picked, and is pleased about it.
func prance() -> void:
	_prance = PRANCE


func shown() -> DogBody:
	return _dogs.get(_shown)


func advance(dt: float) -> void:
	var dog := shown()
	if dog == null:
		return
	super(dt)
	_prance = maxf(_prance - dt, 0.0)
	dog.speed = PRANCE_SPEED if _prance > 0.0 else 0.0
	dog.tick(dt)
