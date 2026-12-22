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
const HINT_AT := 1.2  # s
const HINT_IN := 0.6  # s
const HINT_TEXT := "any key skips"
const FADE := 0.5  # s, to black at the end
## A drive steps the film one frame at a time at this.
const STEP := 1.0 / 60.0
const SETTLE := 5.0  # s, longer than any pose takes
const LEASH_LENGTH := 1.8  # m, as the walk's rope at rest
const LEASH_RADIUS := 0.016
const LEASH_SAMPLES := 10  # per span between anchors
const FLOOR_CLEAR := 0.02  # m, the lowest a sagging leash hangs
const DOOR_SWING := 0.35  # s
const DOOR_ANGLE := 100.0  # degrees, outward (-z), clear of whoever leaves
const SIT_DROP := 0.36  # m, hip to sofa seat
const CROUCH_DROP := 0.08
const REAR_LIFT := 0.12
## Pose tilts about the body's own x: up lifts the nose.
const TILTS: Dictionary[String, float] = {
	"crouch": -0.15, "pull": 0.3, "rear": 0.8, "look_up": 0.1, "stand": 0.0, "sit": 0.0
}
## Above the head, clear of the face, sitting or standing.
const CAPTION_HEIGHT: Dictionary[String, float] = {
	"dog": 1.1, "human": 2.25, "gull": 2.7, "gegant": 4.4
}
const BOSS_FACE: Dictionary[String, float] = {"gull": 2.0, "gegant": 3.6}
const CAPTION_FONT := 64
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
var _view: CapsuleView
var _camera: Camera3D
var _look: Look
var _root: Node3D
var _doors: Array[Dictionary] = []
## Set boxes with moves: {"node", "box"}.
var _movers: Array[Dictionary] = []
var _leash: MeshInstance3D
var _leash_mat: StandardMaterial3D
var _leash_mesh := ArrayMesh.new()
var _leash_index := PackedInt32Array()
var _leash_pos := PackedVector3Array()
var _leash_nor := PackedVector3Array()
## Holding the game's 3D and sound since entering the tree.
var _holding := false
var _hid_3d := false
var _sounds: FilmSounds
var _labels: Dictionary[String, Label3D] = {}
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
	AudioBuses.hush(true)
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
		if not count.has(kind):
			_bodies[actor_name] = _boss(kind, str(cutscene.actor_at(actor_name, 0.0)["pose"]))
			_root.add_child(_bodies[actor_name])
			continue
		var colors := CapsuleView.HUMAN_COLORS
		_index[actor_name] = count[kind]
		var tint: String = cutscene.actors[actor_name]["color"]
		var col := Color(tint) if tint != "" else colors[count[kind] % colors.size()]
		_bodies[actor_name] = _view.add_body(kind == "dog", col)
		if kind == "dog" and stage != null and count[kind] == 0:
			_view.set_breed(stage.breed)
		count[kind] += 1
	_leash = MeshInstance3D.new()
	_leash.mesh = _leash_mesh
	_leash_mat = StandardMaterial3D.new()
	_leash_mat.albedo_color = RopeView.COLORS[0]
	_leash_mat.roughness = 0.6
	_root.add_child(_leash)
	_build_screen()
	_apply()


## A boss, already in the pose the film finds it in.
static func _boss(kind: String, pose: String) -> Node3D:
	if kind == "gull":
		var gull := GullBody.new()
		gull.act(pose, SETTLE)
		return gull
	var giant := GegantBody.new()
	giant.act(pose, SETTLE)
	return giant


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
	_camera.transform = Transform3D(Basis.looking_at(target - eye, Vector3.UP), eye)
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
	_fire_cues()
	_show_captions()
	_hint.modulate.a = clampf((t - HINT_AT) / HINT_IN, 0.0, 1.0)
	_fade.color.a = clampf((t - (cutscene.length - FADE)) / FADE, 0.0, 1.0)
	var sharp: Array[Vector3] = []
	for actor_name: String in _bodies:
		var n := _bodies[actor_name]
		sharp.append(n.position + Vector3.UP * 0.6)
		if not _index.has(actor_name):  # a boss is sharp to the top
			sharp.append(n.position + Vector3.UP * BOSS_FACE[cutscene.actors[actor_name]["kind"]])
	if not _camera.is_inside_tree():
		return
	if stage == null:
		_look.update(_camera, sharp, LENS_SHARE)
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
	var kind: String = cutscene.actors[actor_name]["kind"]
	var pose: String = s["pose"]
	var at: Vector3 = s["at"]
	at.y -= SIT_DROP if pose == "sit" else (CROUCH_DROP if pose == "crouch" else 0.0)
	at.y += REAR_LIFT if pose == "rear" else 0.0
	n.position = at
	var yaw: float = s["yaw"]
	var speed: float = s["speed"]
	var tilt: float = TILTS.get(pose, 0.0)
	n.basis = Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, tilt)
	if n is GullBody:
		var gull: GullBody = n
		gull.act(pose, dt)
	elif n is GegantBody:
		var giant: GegantBody = n
		giant.act(pose, dt)
	else:
		_view.play_part(kind == "dog", _index[actor_name], speed, pose, dt)


## Where anchor `a` is now: a fixed point, or a point on an actor's body.
func anchor_point(a: Variant) -> Vector3:
	if typeof(a) == TYPE_VECTOR3:
		var p: Vector3 = a
		return p
	var parts := str(a).split(".")
	var actor_name := parts[0]
	var kind: String = cutscene.actors[actor_name]["kind"]
	if stage != null and kind == "dog" and parts[1] == "collar":
		var dog: DogBody = _bodies[actor_name]
		return dog.collar_at()  # any breed's, on the walk's own dog
	if kind == "gull":
		var gull: GullBody = _bodies[actor_name]
		return gull.where(Cutscene.ANCHORS["gull.%s" % parts[1]])
	return _bodies[actor_name].transform * Cutscene.ANCHORS["%s.%s" % [kind, parts[1]]]


## The leash's center line through `points`, sagging between each two by
## its share of the slack, never through the floor.
static func leash_line(points: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	if points.size() < 2:
		return out
	var total := 0.0
	for i in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
	var slack := maxf(LEASH_LENGTH - total, 0.0)
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var span := a.distance_to(b)
		# a parabola of span s and depth d is s + 8d²/3s long
		var depth := sqrt(3.0 * span * slack * span / maxf(total, 1e-6) / 8.0)
		for j in LEASH_SAMPLES + (1 if i == points.size() - 2 else 0):
			var u := Cutscene.num(j) / LEASH_SAMPLES
			var p := a.lerp(b, u) + Vector3.DOWN * depth * 4.0 * u * (1.0 - u)
			p.y = maxf(p.y, FLOOR_CLEAR)
			out.append(p)
	return out


func _draw_leash() -> void:
	var pts := PackedVector3Array()
	for a: Variant in cutscene.leash_at(t):
		pts.append(anchor_point(a))
	var center := leash_line(pts)
	if center.size() < 2:
		_leash.visible = false
		return
	_leash.visible = true
	var n := center.size() * RopeView.SIDES
	if _leash_pos.size() != n:
		_leash_pos.resize(n)
		_leash_nor.resize(n)
		_leash_index = RopeView.tube_index(center.size(), RopeView.SIDES)
	RopeView.write_tube(center, LEASH_RADIUS, _leash_pos, _leash_nor)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _leash_pos
	arrays[Mesh.ARRAY_NORMAL] = _leash_nor
	arrays[Mesh.ARRAY_INDEX] = _leash_index
	_leash_mesh.clear_surfaces()
	_leash_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_leash_mesh.surface_set_material(0, _leash_mat)


func _build_set() -> void:
	for b in cutscene.boxes:
		var size: Vector3 = b["size"]
		var center: Vector3 = b["center"]
		var mi := MeshInstance3D.new()
		if b["round"]:
			mi.mesh = SphereMesh.new()  # 1 m across
			mi.scale = size
		else:
			var mesh := BoxMesh.new()
			mesh.size = size
			mi.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = b["color"]
		mat.roughness = 0.85
		if b["glow"]:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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
	_caption.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_caption.offset_top = 60.0
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caption.add_theme_font_size_override("font_size", 56)
	_caption.add_theme_color_override("font_color", Color("#fff1d6"))
	_caption.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.19, 0.92))
	_caption.add_theme_constant_override("outline_size", 14)
	add_child(_caption)
	_hint = Label.new()
	_hint.text = HINT_TEXT
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_right = -28.0
	_hint.offset_bottom = -22.0
	_hint.add_theme_font_size_override("font_size", 18)
	_hint.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9, 0.9))
	_hint.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.07, 0.9))
	_hint.add_theme_constant_override("outline_size", 6)
	add_child(_hint)
	_fade = ColorRect.new()
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)


func _show_captions() -> void:
	var screen: Array[String] = []
	for lbl: Label3D in _labels.values():
		lbl.visible = false
	for c in cutscene.captions_at(t):
		var who: String = c["actor"]
		if who == "" or not _bodies.has(who):
			screen.append(str(c["text"]))
			continue
		if not _labels.has(who):
			var l3 := Label3D.new()
			l3.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l3.no_depth_test = true
			l3.font_size = CAPTION_FONT
			l3.outline_size = 14
			l3.pixel_size = 0.006
			_root.add_child(l3)
			_labels[who] = l3
		var kind: String = cutscene.actors[who]["kind"]
		_labels[who].text = str(c["text"])
		_labels[who].position = _bodies[who].position + Vector3.UP * CAPTION_HEIGHT[kind]
		_labels[who].visible = true
	_caption.text = "\n".join(screen)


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
