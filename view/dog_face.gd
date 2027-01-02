class_name DogFace
extends RefCounted
## What a dog's face does (docs/specs/dog-body.md, The face): how open her mouth is,
## where her tongue is, her lips, brows and lids. `expression` says which of EXPRESSIONS
## she wears, for what she is doing and who she is; `tick` moves toward it.

## What a face can do, each with where it rests. `snarl`, `smile`, `worry` and `frown`
## are other shapes of her head; `lid` is how wide her eyes are.
const REST: Dictionary[String, float] = {
	"jaw": 0.0,
	"pant": 0.0,
	"out": 0.0,
	"lick": 0.0,
	"snarl": 0.0,
	"smile": 0.12,
	"worry": 0.0,
	"frown": 0.0,
	"lid": 1.0,
}
const SHAPES: Array[String] = ["Snarl", "Smile", "Worry", "Frown"]
const EXPRESSIONS: Dictionary[String, Dictionary] = {
	"content": {"smile": 0.45, "lid": 0.86},
	"deadpan": {"smile": 0.0, "lid": 0.66, "frown": 0.25},
	"smile": {"jaw": 0.3, "smile": 1.0, "out": 0.25},
	"grin": {"jaw": 0.55, "pant": 0.25, "smile": 1.0, "out": 0.7, "worry": 0.2, "lid": 1.05},
	"pant": {"jaw": 0.5, "pant": 1.0, "smile": 0.8, "out": 1.0, "lid": 0.9},
	"eager": {"jaw": 0.12, "smile": 0.5, "worry": 0.55, "lid": 1.12},
	"hope": {"worry": 1.0, "smile": 0.1, "lid": 1.12},
	"guilty": {"worry": 1.0, "lid": 0.72},
	"sigh": {"worry": 0.6, "lid": 0.5},
	"scheme": {"frown": 0.6, "smile": 0.8, "lid": 0.5},
	"focus": {"frown": 0.55, "lid": 0.84},
	"sniff": {"frown": 0.2, "worry": 0.25, "lid": 0.78},
	"tug": {"jaw": 0.1, "snarl": 0.6, "frown": 0.7, "lid": 0.8},
	"snarl": {"jaw": 0.22, "snarl": 1.0, "frown": 1.0, "lid": 0.82},
	"bark": {"jaw": 1.0, "snarl": 0.25, "frown": 0.35, "lid": 0.95},
	"startled": {"jaw": 0.16, "worry": 0.9, "lid": 1.2},
	"bliss": {"smile": 0.9, "lid": 0.3, "worry": 0.2},
	"yawn": {"jaw": 1.1, "out": 0.35, "worry": 0.5, "lid": 0.12},
	"lick": {"jaw": 0.16, "lick": 1.0, "lid": 0.8},
	"swim": {"worry": 0.6, "smile": 0.2, "lid": 1.1},
	"asleep": {"lid": 0.08, "smile": 0.3},
}
## A film's feelings that go by another name here.
const FELT: Dictionary[String, String] = {"joy": "grin", "fierce": "snarl"}
## Who each is when nothing is going on, and what they do with the time: a little
## character each, in the order it comes round.
const TEMPERS: Dictionary[String, Dictionary] = {
	"mutt": {"rest": "content", "idles": ["eager", "lick", "scheme", "yawn"]},
	"galgo": {"rest": "hope", "idles": ["sigh", "lick", "startled"]},
	"podenco": {"rest": "eager", "idles": ["startled", "focus", "lick"]},
	"bulldog": {"rest": "deadpan", "idles": ["lick", "sigh", "yawn", "pant"]},
	"gos": {"rest": "focus", "idles": ["content", "pant", "eager"]},
	"chihuahua": {"rest": "focus", "idles": ["snarl", "startled", "snarl", "lick"]},
	"ratonero": {"rest": "eager", "idles": ["focus", "scheme", "lick"]},
	"corgi": {"rest": "smile", "idles": ["grin", "pant", "lick", "grin"]},
	"bichon": {"rest": "content", "idles": ["hope", "bliss", "lick"]},
}
const JAW := 0.46  # rad at 1
const BLEND := 11.0  # 1/s
const SNAP := 26.0  # 1/s, a bark and a fright
const EVERY := 5.2  # s from one idle face to the next
const HOLDS := 1.7  # s
const WINDED := 0.35  # of `breath`, from which she pants standing still
const RUNS := 4.6  # m/s, from which it is a grin

var breath := 0.0  # 0-1, how out of it she is
var _now: Dictionary[String, float] = REST.duplicate()
var _time := 0.0


## What she wears now. `feeling` is a film's, or one somebody gave her.
func expression(dog: DogBody) -> String:
	if dog.feeling != "":
		return FELT.get(dog.feeling, dog.feeling)
	if dog.woof > 0.35:
		return "bark"
	if dog.act != 0 and dog.water <= 0.6:
		return _busy(dog.act)
	if dog.stirred != "":
		return dog.stirred
	var does := _going(dog)
	return does if does != "" else _idle(dog)


## What the way she moves does to her face.
static func _going(dog: DogBody) -> String:
	if dog.water > 0.6:
		return "swim"
	if dog.planted:
		return "tug" if dog.pull > 0.15 else "focus"
	if dog.air >= 0.0 or dog.speed > RUNS:
		return "grin"
	return "focus" if dog.low else ""


static func _busy(act: int) -> String:
	match act:
		DogBusiness.Act.SNIFF:
			return "sniff"
		DogBusiness.Act.DIG:
			return "tug"
	return "bliss"


func _idle(dog: DogBody) -> String:
	if breath > WINDED:
		return "pant"
	if dog.alert:
		return "eager"
	var who: Dictionary = TEMPERS[dog.breed]
	var idles: Array = who["idles"]
	if dog.speed < DogBody.MOVING and fposmod(_time, EVERY) < HOLDS and _time > EVERY:
		return idles[floori(_time / EVERY) % idles.size()]
	return who["rest"]


func tick(dog: DogBody, dt: float) -> void:
	_time += dt
	var gone := dog.speed / RUNS
	breath = move_toward(breath, clampf(gone - 0.3, 0.0, 1.0), dt * (0.22 if gone > 0.5 else 0.1))
	var wears := expression(dog)
	var want: Dictionary = EXPRESSIONS.get(wears, {})
	var k := 1.0 - exp(-(SNAP if wears in ["bark", "startled"] else BLEND) * dt)
	for c: String in REST:
		var goal: float = want.get(c, REST[c])
		_now[c] = lerpf(_now[c], goal, k)


## Lays what it is now on her head: its shapes, the jaw and the tongue.
func show(head: MeshInstance3D, jaw: Node3D, tongue: MeshInstance3D) -> void:
	for i in SHAPES.size():
		_shape(head, i, _now[SHAPES[i].to_lower()])
	var puff := sin(_time * 21.0) * 0.5 + 0.5
	jaw.rotation.x = -JAW * (_now["jaw"] + 0.16 * _now["pant"] * (puff - 0.5))
	_shape(tongue, 0, _now["out"] * (1.0 + 0.1 * _now["pant"] * puff))
	_shape(tongue, 1, _now["lick"] * (0.75 + 0.25 * sin(_time * 9.0)))


## A dog carved in wood or stone (SkinMesh.carving) has one face, and no shapes.
static func _shape(on: MeshInstance3D, index: int, much: float) -> void:
	if index < on.get_blend_shape_count():
		on.set_blend_shape_value(index, much)


## How far her lids slant: over 0 they come down toward the nose, which is cross.
func slant() -> float:
	return 0.34 * (_now["frown"] - 0.8 * _now["worry"])


## How wide her eyes are: 1 at rest, 0 shut.
func lids() -> float:
	return _now["lid"]


func now(what: String) -> float:
	return _now[what]
