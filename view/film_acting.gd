class_name FilmActing
extends RefCounted
## How a film's actors are played (docs/specs/cutscenes.md, Acting): the
## squash before a hop and after it, a knock the camera feels, a door flung
## open, and who gets told to feel what. Pure math over a film's rows.

## What a film has a dog feel: added to the pose, with how wide her eyes are.
const FEELINGS: Dictionary[String, Dictionary] = {
	"hope": {"ears": -0.55, "tail": 0.55, "head": 0.1, "cock": 0.32, "eyes": 1.12},
	"joy": {"ears": -0.3, "tail": 1.0, "head": 0.12, "eyes": 1.05},
	"sigh": {"ears": 0.75, "tail": -0.75, "neck": -0.5, "head": -0.12, "eyes": 0.55},
	"scheme": {"ears": 0.35, "tail": 0.1, "neck": -0.3, "head": 0.05, "eyes": 0.5},
	"fierce": {"ears": 0.5, "tail": 0.4, "neck": -0.35, "head": 0.25, "eyes": 0.78},
	"asleep": {"ears": 0.4, "tail": -0.7, "neck": -0.75, "head": -0.2, "eyes": 0.08},
	"startled": {"ears": -0.7, "tail": 0.0, "head": 0.15, "eyes": 1.2},
}

const READY := 0.2  # s of crouching before a hop
const LAND := 0.42  # s of settling after it
const SNAP := 0.06  # s a shape takes to change as feet leave the ground, and meet it
const SQUASH := 0.16
const STRETCH := 0.13
const SHAKE_TIME := 0.38  # s
const FLUNG_TIME := 0.16  # s, the door
const SETTLE := 5.0  # s, longer than any pose takes


## How high a hopper is at `t`.
static func height(hops: Array[Dictionary], t: float) -> float:
	for h in hops:
		var u := _through(h, t)
		if u >= 0.0 and u <= 1.0:
			return Cutscene.num(h["high"]) * 4.0 * u * (1.0 - u)
	return 0.0


## The shape of a hopper at `t`: down before, long through the air, flat and
## wobbling after. What goes into height comes out of width.
static func stretch(hops: Array[Dictionary], t: float) -> Vector3:
	var tall := 1.0
	for h in hops:
		var from := Cutscene.num(h["from"])
		var to := Cutscene.num(h["to"])
		if t >= from - READY and t < from:
			tall = 1.0 - SQUASH * sin((t - from + READY) / READY * PI * 0.5)
		elif t >= from and t < to:
			var u := (t - from) / (to - from)
			var long := 1.0 + STRETCH * absf(1.0 - 2.0 * u)
			tall = lerpf(1.0 - SQUASH, long, smoothstep(0.0, SNAP, t - from))
		elif t >= to and t < to + SNAP + LAND:
			var w := maxf(t - to - SNAP, 0.0) / LAND
			var flat := 1.0 - SQUASH * exp(-3.6 * w) * cos(w * 9.0) * (1.0 - w)
			tall = lerpf(1.0 + STRETCH, flat, smoothstep(0.0, SNAP, t - to))
	return Vector3(1.0 / sqrt(tall), tall, 1.0 / sqrt(tall))


static func _through(h: Dictionary, t: float) -> float:
	var from := Cutscene.num(h["from"])
	return (t - from) / (Cutscene.num(h["to"]) - from)


## The camera's jolt at `t`, m.
static func shake(rows: Array[Dictionary], t: float) -> Vector3:
	var out := Vector3.ZERO
	for row in rows:
		var since := t - Cutscene.num(row["t"])
		if since < 0.0 or since > SHAKE_TIME:
			continue
		var left := 1.0 - since / SHAKE_TIME
		var size := Cutscene.num(row["size"]) * left * left
		out += Vector3(sin(since * 97.0), sin(since * 71.0 + 1.0), 0.0) * size
	return out


## How open a door is, `since` seconds after it was flung: past its stop,
## back, and still.
static func flung(since: float) -> float:
	if since <= 0.0:
		return 0.0
	if since < FLUNG_TIME:
		return since / FLUNG_TIME * 1.08
	var w := since - FLUNG_TIME
	return 1.0 + 0.08 * exp(-w * 5.0) * cos(w * 14.0)


## A boss, already in the pose the film finds it in.
static func boss(kind: String, pose: String) -> Node3D:
	var n: Node3D
	match kind:
		"gull":
			n = GullBody.new()
		"gat":
			n = GatBody.new()
		"drac":
			n = DracBody.new()
		_:
			n = GegantBody.new()
	played(n, pose, Vector3.INF, SETTLE)
	return n


## Has a cat or a boss act; false for the walk's own dogs and humans.
static func played(n: Node3D, pose: String, seen: Vector3, dt: float) -> bool:
	if n is GullBody:
		var gull: GullBody = n
		gull.act(pose, dt)
	elif n is GegantBody:
		var giant: GegantBody = n
		giant.act(pose, dt)
	elif n is GatBody:
		var bronze: GatBody = n
		bronze.act(pose, dt, 1.0, seen)
	elif n is DracBody:
		var drac: DracBody = n
		drac.act(pose, dt, seen)
	elif n is CatBody:
		var paws: CatBody = n
		cat(paws, pose, seen, dt)
	else:
		return false
	return true


## Where `anchor` (Cutscene.ANCHORS) of a cat or a boss is now.
static func point(n: Node3D, anchor: String) -> Vector3:
	if n is GullBody:
		var gull: GullBody = n
		return gull.where(Cutscene.ANCHORS[anchor])
	if n is GatBody:
		var bronze: GatBody = n
		return bronze.where(GatBody.NOSE)
	if n is DracBody:
		var drac: DracBody = n
		return drac.nose()
	return n.transform * Cutscene.ANCHORS[anchor]


## Tells a dog or a human what to feel and what to look at.
static func brief(n: Node3D, face: String, seen: Vector3) -> void:
	if n is HumanBody:
		var human: HumanBody = n
		human.expression = face
		human.look_at_point = seen
	elif n is DogBody:
		var dog: DogBody = n
		dog.feeling = face
		dog.look_at_point = seen


static func cat(body: CatBody, pose: String, seen: Vector3, dt: float) -> void:
	var k := 1.0 - exp(-6.0 * dt)
	body.wash = lerpf(body.wash, 1.0 if pose == "wash" else 0.0, k)
	body.reach = lerpf(body.reach, 1.0 if pose == "swipe" else 0.0, 1.0 - exp(-22.0 * dt))
	body.wary = lerpf(body.wary, 1.0 if pose == "wary" else 0.0, 1.0 - exp(-18.0 * dt))
	body.asleep = lerpf(body.asleep, 1.0 if pose == "sleep" else 0.0, k * 0.5)
	var to := Vector2.ZERO
	if seen.is_finite():
		var way := seen - CatBody.HEAD_AT
		to = Vector2(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
	body.gaze = body.gaze.lerp(to, k)
	body.tick(dt)
