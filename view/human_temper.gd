class_name HumanTemper
extends RefCounted
## What sort of person somebody is and how their day is going (docs/specs/human-body.md,
## Character): what their face does by itself as they walk along on the phone, and how
## long a scare, a scold or a good dog stays with them. Drawing only.

## Each way to be: the face at rest, what the phone brings out in turn, how low or high
## they start and how fast they get over things (1/s).
const WAYS: Array[Dictionary] = [
	{
		"id": "sunny",
		"rest": "pleased",
		"reel": ["smirk", "laugh", "soft", "whistle", "awe", "grin"],
		"base": 0.35,
		"over": 0.09,
	},
	{
		"id": "calm",
		"rest": "easy",
		"reel": ["hm", "smirk", "yawn", "soft", "doubt"],
		"base": 0.1,
		"over": 0.14,
	},
	{
		"id": "grumpy",
		"rest": "sour",
		"reel": ["cross", "doubt", "sigh", "disgust", "smirk"],
		"base": -0.3,
		"over": 0.05,
	},
	{
		"id": "nervous",
		"rest": "fret",
		"reel": ["startled", "wince", "sorry", "hm", "relief"],
		"base": -0.05,
		"over": 0.07,
	},
	{
		"id": "dreamy",
		"rest": "soft",
		"reel": ["awe", "yawn", "whistle", "smitten", "pleased"],
		"base": 0.25,
		"over": 0.1,
	},
]
const HOLDS := Vector2(1.5, 3.2)  # s a reaction to the phone stays
const GAP := Vector2(2.0, 5.5)  # s at rest between two
const STAYS := 2.6  # s somebody wears what just happened to them
const LOW := -0.45  # of spirits: nothing on the phone is funny
const SPENT := 0.12  # m the shoulders sink, at the lowest

var way: Dictionary = WAYS[0]
var spirits := 0.0  # -1 a terrible walk, 1 a lovely one
var face := ""  # HumanFace.EXPRESSIONS

var _time := 0.0
var _next := 1.5
var _n := 0
var _reacts := false
var _held := 0.0
var _seen := PackedInt32Array()


func be(which: int) -> void:
	way = WAYS[posmod(which, WAYS.size())]
	spirits = way["base"]
	face = way["rest"]
	_n = which


func tick(dt: float) -> void:
	_time += dt
	var base: float = way["base"]
	var over: float = way["over"]
	spirits = move_toward(spirits, base, over * dt)
	_held = maxf(_held - dt, 0.0)
	_next -= dt
	if _held > 0.0 or _next > 0.0:
		return
	_reacts = not _reacts
	var span := HOLDS if _reacts else GAP
	# no two alike, and the same every time a walk is played back
	_next = lerpf(span.x, span.y, 0.5 + 0.5 * sin(_n * 2.4 + _time))
	face = way["rest"]
	if spirits < LOW:
		face = "sulk" if not _reacts else "sigh"
	elif _reacts:
		_n += 1
		var reel: Array = way["reel"]
		face = reel[_n % reel.size()]


## Something happened to them: they wear `look` a while, and it is a better or a worse
## day by `by`.
func moved(look: String, by: float) -> void:
	face = look
	_held = STAYS
	_next = 0.0
	_reacts = true
	spirits = clampf(spirits + by, -1.0, 1.0)


## What a walk does to them: its scolds, good dogs, catches, tumbles.
func witness(ap: HumanAutopilot) -> void:
	var m := ap.mood
	var down := int(ap.state == HumanAutopilot.State.STUMBLE or ap.is_fallen())
	var now := PackedInt32Array([m.scolds, m.good_dogs, m.hero_saves, down, int(ap.phone_broken)])
	if _seen.size() == now.size():
		if now[4] > _seen[4]:
			moved("sorry", -1.0)
		elif now[2] > _seen[2]:
			moved("relief", 0.7)
		elif now[1] > _seen[1]:
			moved("smitten", 0.4)
		elif now[0] > _seen[0]:
			moved("cross", -0.35)
		elif now[3] < _seen[3]:  # up again
			moved("wince", -0.25)
	_seen = now


## How they carry themselves, on top of pose `w`: low spirits hang, a laugh shakes.
func carry(w: Dictionary[String, float]) -> void:
	var low := clampf(-spirits, 0.0, 1.0)
	var high := clampf(spirits, 0.0, 1.0)
	w["curl"] = w.get("curl", 0.0) - 0.16 * low + 0.05 * high
	w["nod"] = w.get("nod", 0.0) - 0.1 * low + 0.05 * high
	match face:
		"laugh":
			w["curl"] += 0.05 * sin(_time * 19.0)
			w["nod"] += 0.16 + 0.05 * sin(_time * 19.0)
		"yawn":
			w["nod"] += 0.3
			w["curl"] += 0.08
		"sigh":
			w["curl"] -= 0.1
		"whistle":
			w["nod"] += 0.08 * sin(_time * 5.2)
