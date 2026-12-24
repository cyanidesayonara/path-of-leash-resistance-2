extends TestCase
## Nobody in a film jumps (docs/specs/cutscenes.md, Checks): every film is
## stepped at 60 frames a second, and what each hand, foot, head and tail does
## from one frame to the next is measured. A cut of the camera may move
## anybody; nothing else may.

const TIER := "full"  # every film, every frame
const DIR := "res://data/cutscenes/"
const DT := 1.0 / 60.0
const JOLT := 0.2  # m a part's step may change by in a frame: a yank, or a fall onto a sofa
const HANDED := 0.12  # m between a thing and the mouth or beak that lets go of it, or takes it
const CUT := 0.05  # s between two camera keys that are a cut


## `n`'s place under `top`, without a scene tree.
static func _under(n: Node3D, top: Node3D) -> Transform3D:
	var out := Transform3D.IDENTITY
	var at: Node = n
	while at != top:
		var here: Node3D = at
		out = here.transform * out
		at = at.get_parent()
	return top.transform * out


static func _parts(p: CutscenePlayer) -> Dictionary[String, Vector3]:
	var out: Dictionary[String, Vector3] = {}
	for who: String in p.cutscene.actors:
		var n := p.body(who)
		if n is HumanBody:
			var h: HumanBody = n
			out[who + "'s head"] = p.anchor_point(who + ".head")
			out[who + "'s phone"] = _under(h.phone, h).origin
			out[who + "'s leash hand"] = p.anchor_point(who + ".hand")
			for i in 2:
				var shoe: Node3D = h.legs[i][2]
				out[who + "'s shoe %d" % i] = _under(shoe, h).origin
		elif n is DogBody:
			var d: DogBody = n
			var tip: Node3D = d.tail_links.back()
			out[who + "'s nose"] = p.anchor_point(who + ".mouth")
			out[who + "'s tail"] = _under(tip, d).origin
			for i in 4:
				var paw: Node3D = d.legs[i].back()
				out[who + "'s paw %d" % i] = _under(paw, d).origin
		elif n is CatBody:
			var c: CatBody = n
			out[who + "'s face"] = _under(c.head, c) * Vector3(0.0, 0.0, -0.1)
	return out


static func _cuts(c: Cutscene) -> Array[float]:
	var out: Array[float] = [0.0]
	for i in range(1, c.camera.size()):
		var at: float = c.camera[i]["t"]
		var before: float = c.camera[i - 1]["t"]
		var ease_to: Cutscene.Ease = c.camera[i]["ease"]
		if at - before < CUT or ease_to == Cutscene.Ease.CUT:
			out.append(at)
	return out


func test_nobody_in_a_film_jumps() -> void:
	for file in DirAccess.get_files_at(DIR):
		var p := CutscenePlayer.of(DIR + file)
		p.manual = true
		p.build()
		var cuts := _cuts(p.cutscene)
		var last: Dictionary[String, Vector3] = {}
		var step: Dictionary[String, Vector3] = {}
		var worst := 0.0
		var what := ""
		while not p.done:
			p.advance(DT)
			var now := _parts(p)
			var cut := false
			for at in cuts:
				cut = cut or absf(p.t - at) < 0.06
			for part: String in now:
				var was: Vector3 = last.get(part, now[part])
				var went := now[part] - was
				var before: Vector3 = step.get(part, went)
				var jolt := went.distance_to(before)
				if jolt > worst and not cut:
					worst = jolt
					what = "%s at %.2f s" % [part, p.t]
				step[part] = went
			last = now
		check(worst <= JOLT, "%s: %s jolts %.2f m in a frame" % [file, what, worst])
		p.free()


## A set is only modeled from where a camera may stand (tools/sculpt/slim.py,
## STAGE): from anywhere else its far things have no backs.
func test_no_camera_leaves_the_stage() -> void:
	var stage := AABB(Vector3(-3.6, 0.0, -4.5), Vector3(7.2, 3.0, 10.0))
	for file in DirAccess.get_files_at(DIR):
		var c := Cutscene.load_file(DIR + file, DataReader.new())
		if c.room == "":
			continue
		for key in c.camera:
			var eye: Vector3 = key["eye"]
			check(stage.has_point(eye), "%s: a camera at %s" % [file, eye])


## What the gull puts down is under her beak, and where Millie picks it up.
func test_the_sandwich_is_put_down_and_picked_up() -> void:
	var p := CutscenePlayer.of(DIR + "la_gavina_settled.json")
	p.manual = true
	p.build()
	var rows: Array[Dictionary] = p.cutscene.boxes[0]["carried"]
	var held := p.anchor_point(rows[0]["by"])
	for i in range(1, rows.size()):
		var at: float = rows[i]["t"]
		while p.t + DT < at:
			p.advance(DT)
			held = p.anchor_point(Cutscene.carrier_at(p.cutscene.boxes[0], p.t))
		var gap := held.distance_to(p.anchor_point(rows[i]["by"]))
		check(gap <= HANDED, "handed over at %.1f s across %.2f m" % [at, gap])
	p.free()
