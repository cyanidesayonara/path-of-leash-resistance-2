class_name CutscenePlayer
extends CanvasLayer
## Plays a Cutscene (docs/specs/cutscenes.md) full screen, in a 3D world of
## its own with its own Look, so the sim never sees it: the set as a cutaway
## diorama, the game's bodies, the leash between its anchors, the camera's
## shots and the tilt-shift lens. Any key, click or pad button skips it.
## Says `finished` once; whoever started it frees it. While it plays, the
## game's own 3D under it is not drawn and its sound is muted: nobody sees
## or hears the world behind a full-screen film.

signal finished(skipped: bool)

## Above every overlay (the title is 25, the metro ride 30).
const LAYER := 40
## A press this early started the film; it does not skip it.
const SKIP_AFTER := 0.25  # s
const CAPTION_PX := 76
const CAPTION_WIDE := 0.065  # of the window's width at most: the longest name still fits
const HINT_AT := 1.2  # s
const HINT_IN := 0.6  # s
const HINT_TEXT := "any key skips"
const FADE := 0.5  # s, to black at the end
## A drive steps the film one frame at a time at this.
const STEP := 1.0 / 60.0
const OPENING := 1.0  # s of settling into the pose a film finds its cast in
const DOOR_SWING := 0.35  # s
const DOOR_ANGLE := 100.0  # degrees, outward (-z), clear of whoever leaves
const LIFTS: Dictionary[String, float] = {"crouch": -0.05, "rear": 0.12}  # m
const LEAN_RATE := 20.0  # 1/s, how fast a body tips into a pose
const ON_LAP := Vector3(0.1, 0.77, -0.17)  # a hand with nothing in it, sitting
const ARM_RATE := 30.0  # 1/s, how fast an arm is pulled straight
const BAR := 0.075  # of the picture, above and below
const BAR_IN := 0.5  # s
## Pose tilts about the body's own x: up lifts the nose.
const TILTS: Dictionary[String, float] = {
	"crouch": -0.15,
	"pull": 0.3,
	"rear": 0.8,
	"look_up": 0.1,
	"stand": 0.0,
	"sit": 0.0,
	"fly": -0.42,
	"stumble": -0.12,
}
## Above the head, clear of the face, sitting or standing.
const CAPTION_HEIGHT: Dictionary[String, float] = {
	"dog": 1.0, "human": 1.72, "cat": 0.62, "gull": 2.7, "gegant": 4.4, "gat": 3.0, "drac": 1.5
}
const BOSS_FACE: Dictionary[String, float] = {
	"cat": 0.4, "gull": 2.0, "gegant": 3.6, "gat": 2.0, "drac": 0.5
}
## The diorama lens all the way: a staged shot (decision 23).
const LENS_SHARE := 1.0

var cutscene: Cutscene
## Where a staged film plays, or null for one with a set of its own; set
## before it enters the tree.
var stage: FilmStage
var t := 0.0
var done := false
var skipped := false
## Stepped by its owner (a drive), not by the frame clock.
var manual := false
## A manual film hears a press only while its owner says so: the drive's
## own press, never a stray key at a capture window.
var listen := false
## Cue names fired so far, in order.
var fired: Array[String] = []
var _cue := 0
var _bodies: Dictionary[String, Node3D] = {}
var _index: Dictionary[String, int] = {}
## How far each actor has tipped (rad) and risen (m) into a pose.
var _leans: Dictionary[String, EaseSpring] = {}
var _arms: Dictionary[String, EaseSpring] = {}
var _view: CapsuleView
var _camera: Camera3D
var _look: Look
var _root: Node3D
var _doors: Array[Dictionary] = []
## Set boxes with moves: {"node", "box"}.
var _movers: Array[Dictionary] = []
var _leash: FilmLeash
var _room: FilmRoom
var _bars: Array[ColorRect] = []
## Holding the game's 3D and sound since entering the tree.
var _holding := false
var _hid_3d := false
var _sounds: FilmSounds
var _bubbles: Dictionary[String, FilmBubble] = {}
var _caption: Label
var _hint: Label
var _fade: ColorRect


## The film at `path`, ready to add; null, with the reasons printed, when
## it cannot be read.
static func of(path: String, fill: Dictionary[String, String] = {}) -> CutscenePlayer:
	var r := DataReader.new()
	var c := Cutscene.load_file(path, r)
	for e in r.errors:
		printerr("cutscene: ", e)
	if c == null or not r.errors.is_empty():
		return null
	c.fill(fill)
	var p := CutscenePlayer.new()
	p.cutscene = c
	return p


func _ready() -> void:
	build()


func _enter_tree() -> void:
	var vp := get_viewport()
	_holding = true
	_hid_3d = not vp.disable_3d
	vp.disable_3d = true
	AudioBuses.hush(cutscene.hushes())
	if stage != null:
		stage.clear()


func _exit_tree() -> void:
	_restore()


## Builds the film's world; _ready does, and a test without a scene tree.
func build() -> void:
	if _root != null:
		return
	layer = LAYER
	var box := SubViewportContainer.new()
	box.stretch = true
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var vp := SubViewport.new()
	vp.own_world_3d = stage == null
	box.add_child(vp)
	_root = Node3D.new()
	vp.add_child(_root)
	_camera = Camera3D.new()
	if stage == null:
		_look = Look.new()
		_root.add_child(_look)
		var opts: Dictionary[String, String] = {"lens": "full", "light": cutscene.light}
		_look.setup(opts, null)
		if cutscene.room != "":
			_room = FilmRoom.new()
			_root.add_child(_room)
			_room.build(cutscene.room, cutscene.light == "golden")
			_room.light(_look)
	else:
		_root.position = stage.at
		_camera.compositor = stage.lens_for_film()
	_root.add_child(_camera)
	_camera.current = true
	_build_set()
	_view = CapsuleView.new()
	_root.add_child(_view)
	_sounds = FilmSounds.new()
	_root.add_child(_sounds)
	var count: Dictionary[String, int] = {"dog": 0, "human": 0}
	for actor_name: String in cutscene.actors:
		var kind: String = cutscene.actors[actor_name]["kind"]
		if kind == "cat":
			_bodies[actor_name] = CatBody.new()
			_root.add_child(_bodies[actor_name])
			continue
		if not count.has(kind):
			_bodies[actor_name] = FilmActing.boss(
				kind, str(cutscene.actor_at(actor_name, 0.0)["pose"])
			)
			_root.add_child(_bodies[actor_name])
			continue
		_index[actor_name] = count[kind]
		var tint: String = cutscene.actors[actor_name]["color"]
		_bodies[actor_name] = _view.add_body(kind == "dog", tint)
		if kind == "dog" and stage != null and count[kind] == 0:
			_view.set_breed(stage.breed)
		count[kind] += 1
	_leash = FilmLeash.new()
	_root.add_child(_leash)
	_build_screen()
	_apply(OPENING)


func _process(delta: float) -> void:
	if not manual:
		advance(delta)


## Moves the film on by `dt` seconds; finishes it at its length.
func advance(dt: float) -> void:
	if done:
		return
	t = minf(t + dt, cutscene.length)
	if _root != null:
		_apply(dt)
	else:
		_fire_cues()
	if t >= cutscene.length:
		_finish()


## Skips the film, unless it is done or the press came too early.
func skip() -> bool:
	if done or t < SKIP_AFTER:
		return false
	skipped = true
	_finish()
	return true


## True for a press that skips: a key (not the volume keys, which are the
## system's), a mouse button or a gamepad button.
static func is_skip(event: InputEvent) -> bool:
	if event is InputEventKey:
		var k: InputEventKey = event
		return (
			k.pressed
			and not k.echo
			and not k.keycode in [KEY_VOLUMEUP, KEY_VOLUMEDOWN, KEY_VOLUMEMUTE]
		)
	if event is InputEventMouseButton:
		var m: InputEventMouseButton = event
		var wheel := [
			MOUSE_BUTTON_WHEEL_UP,
			MOUSE_BUTTON_WHEEL_DOWN,
			MOUSE_BUTTON_WHEEL_LEFT,
			MOUSE_BUTTON_WHEEL_RIGHT
		]
		return m.pressed and not m.button_index in wheel
	if event is InputEventJoypadButton:
		return event.is_pressed()
	return false


func _input(event: InputEvent) -> void:
	if hear(event):
		get_viewport().set_input_as_handled()


## Takes `event` while the film plays: a skip skips it, if the film may
## hear it. True when the event is the film's, so nothing under it sees it.
func hear(event: InputEvent) -> bool:
	if done:
		return false
	if is_skip(event) and (listen or not manual):
		skip()
	return (
		event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton
	)


## The film's state for a drive's report.
func state() -> Dictionary:
	return {
		"id": cutscene.id,
		"t": snappedf(t, 0.001),
		"length": cutscene.length,
		"done": done,
		"skipped": skipped,
		"fired": fired.duplicate(),
	}


func _finish() -> void:
	done = true
	_restore()
	finished.emit(skipped)


## Gives the game back its 3D and its sound, once.
func _restore() -> void:
	if not _holding:
		return
	_holding = false
	if _hid_3d and is_inside_tree():
		get_viewport().disable_3d = false
	AudioBuses.hush(false)
	if stage != null:
		stage.give_back()


func _apply(dt := STEP) -> void:
	for actor_name: String in _bodies:
		_place(actor_name, dt)
	_draw_leash()
	var c := cutscene.camera_at(t)
	var eye: Vector3 = c["eye"]
	var target: Vector3 = c["target"]
	_camera.fov = c["fov"]
	var shaken := FilmActing.shake(cutscene.shakes, t)
	var way := (target - eye).normalized() + shaken * 0.4
	_camera.transform = Transform3D(Basis.looking_at(way, Vector3.UP), eye + shaken * 0.25)
	for m in _movers:
		var node: Node3D = m["node"]
		var box: Dictionary = m["box"]
		var by: Variant = Cutscene.carrier_at(box, t)
		if by == null:
			node.position = Cutscene.box_at(box, t)
		else:
			var held: Vector3 = box["offset"]
			node.position = anchor_point(by) + held
	for d in _doors:
		var k := clampf((t - Cutscene.num(d["open_at"])) / DOOR_SWING, 0.0, 1.0)
		var pivot: Node3D = d["pivot"]
		pivot.rotation.y = deg_to_rad(DOOR_ANGLE) * Cutscene.eased(Cutscene.Ease.IO, k)
	if _room != null and _room.pieces.has("Door") and cutscene.door_at >= 0.0:
		var since := t - cutscene.door_at
		_room.pieces["Door"].rotation.y = deg_to_rad(FilmRoom.DOOR_ANGLE) * FilmActing.flung(since)
	_fire_cues()
	_show_captions()
	var shut := BAR * Cutscene.eased(Cutscene.Ease.IO, clampf(t / BAR_IN, 0.0, 1.0))
	_bars[0].anchor_bottom = shut
	_bars[1].anchor_top = 1.0 - shut
	_hint.modulate.a = clampf((t - HINT_AT) / HINT_IN, 0.0, 1.0)
	_fade.color.a = clampf((t - (cutscene.length - FADE)) / FADE, 0.0, 1.0)
	var sharp: Array[Vector3] = []
	for actor_name: String in _bodies:
		var n := _bodies[actor_name]
		sharp.append(n.position + Vector3.UP * 0.6)
		if not _index.has(actor_name):  # a boss is sharp to the top
			sharp.append(n.position + Vector3.UP * BOSS_FACE[cutscene.actors[actor_name]["kind"]])
	if _bodies.is_empty():
		sharp.append(c["target"])
	if not _camera.is_inside_tree():
		return
	if stage == null:
		_look.update(_camera, sharp, LENS_SHARE, true)
	else:
		stage.focus(_camera, sharp, LENS_SHARE)


func _fire_cues() -> void:
	while _cue < cutscene.cues.size() and Cutscene.num(cutscene.cues[_cue]["t"]) <= t:
		var cue := str(cutscene.cues[_cue]["name"])
		fired.append(cue)
		if _sounds != null and not manual:
			_sounds.play(cue)
		if cue == "bark" and _view != null:
			_view.bark()
		_cue += 1


func _place(actor_name: String, dt: float) -> void:
	var s := cutscene.actor_at(actor_name, t)
	var n := _bodies[actor_name]
	var actor := cutscene.actors[actor_name]
	var kind: String = actor["kind"]
	var pose: String = s["pose"]
	var at: Vector3 = s["at"]
	var up: float = LIFTS.get(pose, 0.0)
	var leaning: float = TILTS.get(pose, 0.0)
	if not _leans.has(actor_name):
		_leans[actor_name] = EaseSpring.new()
	var lean := _leans[actor_name].step(Vector3(leaning, up, 0.0), LEAN_RATE, dt)
	at.y += lean.y
	if n is HumanBody:
		var person: HumanBody = n
		at.y -= (HumanBody.SIT_DROP + HumanBody.HIP_Y * (person.tall - 1.0)) * person.sat
	var hops: Array[Dictionary] = actor["hops"]
	at.y += FilmActing.height(hops, t)
	n.position = at
	var yaw: float = s["yaw"]
	var speed: float = s["speed"]
	var turned := Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, lean.x)
	var tall := 1.0
	if n is HumanBody:
		tall = (n as HumanBody).tall
	n.basis = turned.scaled_local(FilmActing.stretch(hops, t) * tall)
	if not FilmActing.played(n, pose, _seen(actor_name), dt):
		FilmActing.brief(n, cutscene.face_at(actor_name, t), _seen(actor_name))
		if n is HumanBody:
			_reach_for_leash(actor_name, pose, dt)
		_view.play_part(kind == "dog", _index[actor_name], speed, pose, dt)


## What `actor_name` looks at, in their own frame, or INF.
func _seen(actor_name: String) -> Vector3:
	var at: Variant = cutscene.look_at(actor_name, t)
	if at == null:
		return Vector3.INF
	return _bodies[actor_name].transform.affine_inverse() * anchor_point(at)


## A human being pulled along is all arm.
func _reach_for_leash(actor_name: String, pose: String, dt: float) -> void:
	var person: HumanBody = _bodies[actor_name]
	var held := cutscene.leash_at(t)
	var free := not held.has(actor_name + ".hand")
	var goal := HumanBody.REST_HAND.lerp(ON_LAP, person.sat if free else 0.0)
	if pose in ["fly", "stumble", "yank"] and held.size() == 2 and held.has(actor_name + ".hand"):
		var other: Variant = held[1 - held.find(actor_name + ".hand")]
		var to := person.transform.affine_inverse() * anchor_point(other)
		var from := Vector3(0.15, 1.1, 0.0)
		goal = from + (to - from).normalized() * 0.52
	if not _arms.has(actor_name):
		_arms[actor_name] = EaseSpring.new()
		_arms[actor_name].at = goal
	person.leash_hand = _arms[actor_name].step(goal, ARM_RATE, dt)


## Where anchor `a` is now: a fixed point, or a point on an actor's body.
func anchor_point(a: Variant) -> Vector3:
	if typeof(a) == TYPE_VECTOR3:
		var p: Vector3 = a
		return p
	var parts := str(a).split(".")
	var actor_name := parts[0]
	var kind: String = cutscene.actors[actor_name]["kind"]
	if kind == "dog":
		var dog: DogBody = _bodies[actor_name]
		if parts[1] == "collar":
			return dog.neck_at()
		return dog.head_at(
			DogBody.MOUTH if parts[1] == "mouth" else DogBody.EYE_AT * Vector3(0, 1, 1)
		)
	if kind == "human":
		var person: HumanBody = _bodies[actor_name]
		return person.transform * person.point(parts[1])
	return FilmActing.point(_bodies[actor_name], "%s.%s" % [kind, parts[1]])


func _draw_leash() -> void:
	var points := PackedVector3Array()
	var held := cutscene.leash_at(t)
	for a: Variant in held:
		points.append(anchor_point(a))
	for actor_name in _bodies:
		if _bodies[actor_name] is HumanBody:
			(_bodies[actor_name] as HumanBody).hold_reel(held.has(actor_name + ".hand"))
	if held.size() > 1:
		var end := held.size() - 1
		var bits := str(held[end]).split(".")
		var mouth := Basis.IDENTITY
		if bits[bits.size() - 1] == "mouth":
			mouth = (_bodies[bits[0]] as DogBody).head_way()
		points[end] = _leash.lay_reel(points[end], not str(held[end]).ends_with(".hand"), mouth)
	var dogs: Array[DogBody] = []
	for i in held.size():
		if points.size() > 1 and str(held[i]).ends_with(".collar"):
			var dog: DogBody = _bodies[str(held[i]).split(".")[0]]
			points[i] = dog.clip_leash(points[i + 1] if i == 0 else points[i - 1])
			dogs.append(dog)
	_leash.draw(points, dogs)


func _build_set() -> void:
	for b in cutscene.boxes:
		var size: Vector3 = b["size"]
		var center: Vector3 = b["center"]
		var mi := MeshInstance3D.new()
		if b["round"]:
			mi.mesh = SphereMesh.new()  # 1 m across
			mi.scale = size
		elif b["mug"]:
			mi.mesh = FilmRoom.mug(size)
		else:
			var mesh := BoxMesh.new()
			mesh.size = size
			mi.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = b["color"]
		mat.roughness = 0.85
		if b["glow"]:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if b["mug"]:
			var tea := StandardMaterial3D.new()
			tea.albedo_color = Color("#3a2014")
			mi.set_surface_override_material(0, mat)
			mi.set_surface_override_material(1, mat)
			mi.set_surface_override_material(2, tea)
		else:
			mi.material_override = mat
		if not b["shadow"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var open_at: float = b["open_at"]
		if open_at >= 0.0:
			var hinge: float = b["hinge"]
			var pivot := Node3D.new()
			pivot.position = Vector3(hinge, 0.0, center.z)
			mi.position = Vector3(center.x - hinge, center.y, 0.0)
			pivot.add_child(mi)
			_root.add_child(pivot)
			_doors.append({"pivot": pivot, "open_at": open_at})
		else:
			mi.position = Cutscene.box_at(b, t)
			_root.add_child(mi)
			var moves: Array[Dictionary] = b["moves"]
			if not moves.is_empty() or Cutscene.carrier_at(b, 0.0) != null:
				_movers.append({"node": mi, "box": b})
	for l in cutscene.lights:
		var omni := OmniLight3D.new()
		omni.position = l["at"]
		omni.light_color = l["color"]
		omni.light_energy = l["energy"]
		omni.omni_range = l["range"]
		_root.add_child(omni)


func _build_screen() -> void:
	_caption = Label.new()
	_caption.anchor_right = 1.0
	_caption.anchor_top = 0.76
	_caption.anchor_bottom = 0.9
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.theme_type_variation = FilmBubble.ROLE
	_caption.add_theme_color_override("font_color", FilmBubble.PAPER)
	_caption.add_theme_color_override("font_shadow_color", Color(0.08, 0.04, 0.12, 0.55))
	_caption.add_theme_constant_override("shadow_offset_y", 5)
	_caption.add_theme_constant_override("shadow_outline_size", 16)
	add_child(_caption)
	_hint = Label.new()
	_hint.text = HINT_TEXT
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_right = -28.0
	_hint.offset_bottom = -20.0
	_hint.add_theme_font_size_override("font_size", 18)
	_hint.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9, 0.9))
	_hint.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.07, 0.9))
	_hint.add_theme_constant_override("outline_size", 6)
	add_child(_hint)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color("#0c0a0d")
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0
		bar.anchor_bottom = bar.anchor_top
		add_child(bar)
		move_child(bar, 1)
		_bars.append(bar)
	_fade = ColorRect.new()
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)


func _show_captions() -> void:
	var screen: Array[String] = []
	for bubble: FilmBubble in _bubbles.values():
		bubble.visible = false
	for c in cutscene.captions_at(t):
		var who: String = c["actor"]
		if who == "" or not _bodies.has(who):
			screen.append(str(c["text"]))
			continue
		if not _bubbles.has(who):
			_bubbles[who] = FilmBubble.new()
			add_child(_bubbles[who])
			move_child(_bubbles[who], 1)
		var kind: String = cutscene.actors[who]["kind"]
		var since := t - Cutscene.num(c["from"])
		var left := Cutscene.num(c["to"]) - t
		_bubbles[who].say(str(c["text"]), since, left)
		if _camera.is_inside_tree():
			var over := _bodies[who].position + Vector3.UP * CAPTION_HEIGHT[kind]
			_bubbles[who].point_at(_camera.unproject_position(_root.to_global(over)))
	_caption.text = "\n".join(screen)
	if _caption.is_inside_tree():
		var px := caption_px(_caption.get_viewport_rect().size.x)
		_caption.add_theme_font_size_override("font_size", px)


## The caption's size in a window `wide` pixels wide.
static func caption_px(wide: float) -> int:
	return mini(CAPTION_PX, int(wide * CAPTION_WIDE))


## Body `actor_name`'s node, for checks.
func body(actor_name: String) -> Node3D:
	return _bodies.get(actor_name)


## Whether the leash shows, and how far the end has faded (0-1), for checks.
func leash_shown() -> bool:
	return _leash != null and _leash.visible


func fade() -> float:
	return _fade.color.a if _fade != null else 0.0


## The film's camera, for a drive's shot: where it stands, looks and its fov.
func camera_pose() -> Dictionary:
	if _camera == null:
		return {}
	var at := _camera.transform.origin
	var ahead := -_camera.transform.basis.z
	return {"at": [at.x, at.y, at.z], "ahead": [ahead.x, ahead.y, ahead.z], "fov": _camera.fov}
