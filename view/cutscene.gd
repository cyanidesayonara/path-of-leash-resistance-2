class_name Cutscene
extends RefCounted
## A cutscene as data (docs/specs/cutscenes.md): its set, its actors' keys,
## the leash's anchors, the camera's shots, cues and captions, and where
## each stands at a time. Pure data and math; CutscenePlayer draws it.

enum Ease { CUT, LINEAR, IO }

const EASES: Array[String] = ["cut", "linear", "io"]
## Who may act, and the poses each has.
const POSES: Dictionary[String, Array] = {
	"dog": ["stand", "sit", "crouch", "pull", "rear", "look_up", "sniff", "plant"],
	"human": ["stand", "sit", "crouch", "pull", "rear", "look_up", "film"],
	"gull": GullBody.ACTS,
	"gegant": GegantBody.ACTS,
}
## Points on a body a leash may hang from, in the body's own frame (-z is
## forward): the dog's mouth and collar, the human's free right hand.
const ANCHORS: Dictionary[String, Vector3] = {
	"dog.mouth": Vector3(0.0, 0.58, -0.6),
	"dog.collar": Vector3(0.0, 0.48, -0.28),
	"human.hand": Vector3(0.3, 0.86, -0.05),
	"gull.beak": Vector3(0.0, 1.88, -1.27),
}

var id := ""
var length := 0.0
## The light it plays in: "day" or "golden" (Look's lights).
var light := "day"
## An anchor of the walk's own layout the film plays at, or "" for a set of
## its own (FilmStage).
var stage := ""
## Each {center: Vector3, size: Vector3, color: Color, shadow: bool,
## glow: bool, open_at: float (a door's swing, or -1), hinge: float (x),
## round: bool, carried: Array of {t, by: String or Vector3}, offset: Vector3}.
var boxes: Array[Dictionary] = []
## Each {at: Vector3, color: Color, energy: float, range: float}.
var lights: Array[Dictionary] = []
## actor name -> {kind: String, keys: Array of {t, at, yaw, pose, ease},
## color: String ("" for the game's color of its kind)}.
var actors: Dictionary[String, Dictionary] = {}
## Each {t, anchors: Array of String or Vector3}.
var leash: Array[Dictionary] = []
## Each {t, eye, target, fov, ease}.
var camera: Array[Dictionary] = []
## Each {t, name}, in time order.
var cues: Array[Dictionary] = []
## Each {from, to, text, actor} (actor "" for the screen).
var captions: Array[Dictionary] = []


static func load_file(path: String, r: DataReader) -> Cutscene:
	if not FileAccess.file_exists(path):
		r.fail(path, "file not found")
		return null
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		r.fail(path, "is not a JSON object")
		return null
	var doc: Dictionary = parsed
	return from_dict(doc, path, r)


static func from_dict(doc: Dictionary, ctx: String, r: DataReader) -> Cutscene:
	var c := Cutscene.new()
	c.id = r.text(doc, "id", ctx)
	c.length = r.num(doc, "length", ctx)
	if c.length <= 0.0:
		r.fail(ctx, "length must be above 0")
	c.light = r.text(doc, "light", ctx, "day", false)
	if c.light not in ["day", "golden"]:
		r.fail(ctx, "light %s is not day or golden" % c.light)
	c.stage = r.text(doc, "stage", ctx, "", false)
	c._read_actors(doc, ctx, r)
	for b in r.dicts(doc, "set", ctx):
		var box := {
			"center": r.vec3(b, "box", ctx) if b.has("box") else Vector3.ZERO,
			"size": r.vec3(b, "size", ctx),
			"color": _color(r.text(b, "color", ctx, "#808080", false), ctx, r),
			"shadow": r.flag(b, "shadow", ctx, true),
			"glow": r.flag(b, "glow", ctx),
			"open_at": r.num(b, "open_at", ctx, -1.0, false),
			"hinge": r.num(b, "hinge", ctx, 0.0, false),
			"round": r.flag(b, "round", ctx),
			"offset": r.vec3(b, "offset", ctx) if b.has("offset") else Vector3.ZERO,
		}
		var moves: Array[Dictionary] = []
		for row in _rows(b, "moves", "%s: a set box's moves" % ctx, 2, c.length, r):
			moves.append(
				{"t": num(row[0]), "at": _v3(row[1], ctx, r), "ease": _ease(row, 2, ctx, r)}
			)
		if not moves.is_empty() and num(box["open_at"]) >= 0.0:
			r.fail(ctx, "a door cannot also move")
		box["moves"] = moves
		var carried: Array[Dictionary] = []
		for row in _rows(b, "carried", "%s: a carried box" % ctx, 2, c.length, r):
			carried.append({"t": num(row[0]), "by": c._anchor(row[1], ctx, r)})
		box["carried"] = carried
		if carried.is_empty() and not b.has("box"):
			r.fail(ctx, "a set box is neither placed (box) nor carried")
		c.boxes.append(box)
	for l in r.dicts(doc, "lights", ctx):
		var omni := {
			"at": r.vec3(l, "omni", ctx),
			"color": _color(r.text(l, "color", ctx, "#ffffff", false), ctx, r),
			"energy": r.num(l, "energy", ctx, 1.0, false),
			"range": r.num(l, "range", ctx, 6.0, false),
		}
		c.lights.append(omni)
	var lw := "%s: leash" % ctx
	for row in _rows(doc, "leash", lw, 2, c.length, r):
		var anchors: Array = []
		var raw_v: Variant = row[1]
		var raw: Array = raw_v if typeof(raw_v) == TYPE_ARRAY else []
		for a_v: Variant in raw:
			anchors.append(c._anchor(a_v, lw, r))
		c.leash.append({"t": num(row[0]), "anchors": anchors})
	var cw := "%s: camera" % ctx
	for row in _rows(doc, "camera", cw, 4, c.length, r):
		var fov := _num(row[3], cw, "fov", r)
		if fov < 1.0 or fov > 179.0:
			r.fail(cw, "fov %.1f is not within 1-179" % fov)
		var shot := {
			"t": num(row[0]),
			"eye": _v3(row[1], cw, r),
			"target": _v3(row[2], cw, r),
			"fov": clampf(fov, 1.0, 179.0),
			"ease": _ease(row, 4, cw, r),
		}
		c.camera.append(shot)
	for row in _rows(doc, "cues", "%s: cues" % ctx, 2, c.length, r):
		c.cues.append({"t": num(row[0]), "name": str(row[1])})
	var pw := "%s: captions" % ctx
	for row in _rows(doc, "captions", pw, 3, c.length, r):
		var to := _num(row[1], pw, "to", r)
		if to <= num(row[0]):
			r.fail(pw, "%s ends before it starts" % str(row[2]))
		var who := str(row[3]) if row.size() > 3 else ""
		if who != "" and not c.actors.has(who):
			r.fail(pw, "%s names no actor %s" % [str(row[2]), who])
		c.captions.append({"from": num(row[0]), "to": to, "text": str(row[2]), "actor": who})
	if c.camera.is_empty():
		r.fail(ctx, "has no camera keys")
	return c


func _read_actors(doc: Dictionary, ctx: String, r: DataReader) -> void:
	var acts := r.obj(doc, "actors", ctx)
	for name_v: Variant in acts:
		var actor_name := str(name_v)
		var where := "%s: %s" % [ctx, actor_name]
		var a_v: Variant = acts[name_v]
		var a: Dictionary = a_v if typeof(a_v) == TYPE_DICTIONARY else {}
		if typeof(a_v) != TYPE_DICTIONARY:
			r.fail(where, "is not an object")
		var kind := r.text(a, "kind", where)
		if not POSES.has(kind):
			r.fail(where, "kind %s is not one of %s" % [kind, POSES.keys()])
		var keys: Array[Dictionary] = []
		for row in _rows(a, "keys", where, 4, length, r):
			var pose := str(row[3])
			var known: Array = POSES.get(kind, [])
			if not known.has(pose):
				r.fail(where, "pose %s is not one of %s" % [pose, known])
			var key := {
				"t": num(row[0]),
				"at": _v3(row[1], where, r),
				"yaw": _num(row[2], where, "yaw", r),
				"pose": pose,
				"ease": _ease(row, 4, where, r),
			}
			keys.append(key)
		if keys.is_empty():
			r.fail(where, "has no keys")
		var tint := r.text(a, "color", where, "", false)
		if tint != "":
			_color(tint, where, r)
		actors[actor_name] = {"kind": kind, "keys": keys, "color": tint}


## A point on an actor ("millie.collar") or a fixed one, checked.
func _anchor(v: Variant, ctx: String, r: DataReader) -> Variant:
	if typeof(v) != TYPE_STRING:
		return _v3(v, ctx, r)
	var parts := str(v).split(".")
	if parts.size() != 2 or not actors.has(parts[0]):
		r.fail(ctx, "anchor %s names no actor" % v)
	elif not ANCHORS.has("%s.%s" % [actors[parts[0]]["kind"], parts[1]]):
		r.fail(ctx, "anchor %s is not a %s's" % [v, actors[parts[0]]["kind"]])
	return str(v)


## Eases `k` (0-1 through a segment) as the segment's later key says.
static func eased(e: Ease, k: float) -> float:
	match e:
		Ease.CUT:
			return 0.0 if k < 1.0 else 1.0
		Ease.LINEAR:
			return k
	return k * k * (3.0 - 2.0 * k)


## The segment of `keys` round `t`: [i, k], k eased toward key i + 1.
static func segment(keys: Array[Dictionary], t: float) -> Array:
	if keys.is_empty() or t <= num(keys[0]["t"]):
		return [0, 0.0]
	for i in keys.size() - 1:
		var t1: float = keys[i + 1]["t"]
		if t < t1:
			var t0: float = keys[i]["t"]
			var e: Ease = keys[i + 1]["ease"]
			return [i, eased(e, (t - t0) / maxf(t1 - t0, 1e-6))]
	return [keys.size() - 1, 0.0]


## Where actor `actor_name` is at `t`: {at, yaw (degrees), pose, speed (m/s)}.
func actor_at(actor_name: String, t: float) -> Dictionary:
	var keys: Array[Dictionary] = actors[actor_name]["keys"]
	var seg := segment(keys, t)
	var i: int = seg[0]
	var k: float = seg[1]
	var a: Dictionary = keys[i]
	var b: Dictionary = keys[mini(i + 1, keys.size() - 1)]
	var at_a: Vector3 = a["at"]
	var at_b: Vector3 = b["at"]
	var span: float = num(b["t"]) - num(a["t"])
	var moving := i + 1 < keys.size() and t >= num(a["t"]) and span > 0.0
	var e: Ease = b["ease"]
	return {
		"at": at_a.lerp(at_b, k),
		"yaw": rad_to_deg(lerp_angle(deg_to_rad(num(a["yaw"])), deg_to_rad(num(b["yaw"])), k)),
		"pose": a["pose"],
		"speed": at_a.distance_to(at_b) / span if moving and e != Ease.CUT else 0.0,
	}


## Where a set box's centre is at `t`: its `box`, or along its `moves`.
static func box_at(box: Dictionary, t: float) -> Vector3:
	var keys: Array[Dictionary] = box["moves"]
	if keys.is_empty():
		return box["center"]
	var seg := segment(keys, t)
	var i: int = seg[0]
	var a: Vector3 = keys[i]["at"]
	var b: Vector3 = keys[mini(i + 1, keys.size() - 1)]["at"]
	var k: float = seg[1]
	return a.lerp(b, k)


## The camera at `t`: {eye, target, fov}.
func camera_at(t: float) -> Dictionary:
	var seg := segment(camera, t)
	var i: int = seg[0]
	var k: float = seg[1]
	var a: Dictionary = camera[i]
	var b: Dictionary = camera[mini(i + 1, camera.size() - 1)]
	var eye_a: Vector3 = a["eye"]
	var eye_b: Vector3 = b["eye"]
	var target_a: Vector3 = a["target"]
	var target_b: Vector3 = b["target"]
	return {
		"eye": eye_a.lerp(eye_b, k),
		"target": target_a.lerp(target_b, k),
		"fov": lerpf(num(a["fov"]), num(b["fov"]), k),
	}


## Who or where a carried box is with at `t`, or null when it is not carried.
static func carrier_at(box: Dictionary, t: float) -> Variant:
	var out: Variant = null
	var rows: Array[Dictionary] = box["carried"]
	for key in rows:
		if out == null or num(key["t"]) <= t:
			out = key["by"]
	return out


## The leash's anchors at `t`: the last key's at or before it.
func leash_at(t: float) -> Array:
	var out: Array = []
	for key in leash:
		if num(key["t"]) <= t:
			out = key["anchors"]
	return out


## Fills each caption's {key} with `values[key]`: a film shared by the
## barris names the one it plays in.
func fill(values: Dictionary[String, String]) -> void:
	for c in captions:
		var line: String = c["text"]
		var text := String(TranslationServer.translate(line))
		for k: String in values:
			text = text.replace("{%s}" % k, values[k])
		c["text"] = text


## The captions showing at `t`.
func captions_at(t: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in captions:
		if t >= num(c["from"]) and t < num(c["to"]):
			out.append(c)
	return out


## Facing for a yaw in degrees (0 faces -z).
static func facing(yaw: float) -> Vector3:
	return Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3.FORWARD


## Rows of `key`, each a list of at least `least` fields led by a time:
## a number, in order, within 0 and `end`.
static func _rows(
	d: Dictionary, key: String, ctx: String, least: int, end: float, r: DataReader
) -> Array[Array]:
	var out: Array[Array] = []
	var v: Variant = d.get(key, [])
	if typeof(v) != TYPE_ARRAY:
		r.fail(ctx, "%s is not a list" % key)
		return out
	var rows: Array = v
	var last := -INF
	for row_v: Variant in rows:
		if typeof(row_v) != TYPE_ARRAY:
			r.fail(ctx, "a %s row is not a list" % key)
			continue
		var row: Array = row_v
		if row.size() < least:
			r.fail(ctx, "a %s row has %d fields, wants %d" % [key, row.size(), least])
			continue
		var t := _num(row[0], ctx, "a %s time" % key, r)
		if t < last:
			r.fail(ctx, "%s rows go back in time at %.2f" % [key, t])
		if t < 0.0 or t > end:
			r.fail(ctx, "a %s row at %.2f is outside 0-%.2f" % [key, t, end])
		last = t
		out.append(row)
	return out


## A number, or a failure that says which.
static func _num(v: Variant, ctx: String, what: String, r: DataReader) -> float:
	if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT:
		r.fail(ctx, "%s must be a number, not %s" % [what, str(v)])
	return num(v)


static func _color(text: String, ctx: String, r: DataReader) -> Color:
	if not Color.html_is_valid(text):
		r.fail(ctx, "color %s is not #rrggbb" % text)
		return Color.MAGENTA
	return Color(text)


## A number from loose data, 0 when it is none.
static func num(v: Variant) -> float:
	if typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT:
		var f: float = v
		return f
	return 0.0


static func _v3(v: Variant, ctx: String, r: DataReader) -> Vector3:
	if typeof(v) == TYPE_ARRAY:
		var a: Array = v
		if a.size() == 3:
			return Vector3(
				_num(a[0], ctx, "x", r), _num(a[1], ctx, "y", r), _num(a[2], ctx, "z", r)
			)
	r.fail(ctx, "%s is not [x, y, z]" % str(v))
	return Vector3.ZERO


static func _ease(row: Array, at: int, ctx: String, r: DataReader) -> Ease:
	if row.size() <= at:
		return Ease.IO
	var i := EASES.find(str(row[at]))
	if i < 0:
		r.fail(ctx, "ease %s is not one of %s" % [row[at], EASES])
		return Ease.IO
	return i as Ease
