class_name SessionSpeech
extends Node
## Puts what is said in the street (view/speech.gd) into bubbles on the screen
## (docs/specs/speech.md): over the main camera's picture and, when the screen is cut in
## two, over the second player's half.

const LAYER := -2  # under the second half of a split screen, and so under the HUD

var main := SpeechBubbles.new()
var second: SpeechBubbles
var _sess: Session


static func mount(sess: Session) -> void:
	var s := SessionSpeech.new()
	s.name = "Speech"
	s._sess = sess
	sess.add_child(s)


func _ready() -> void:
	process_priority = 100  # after the cameras and whoever speaks
	_layer(self, main)
	if _sess.split != null:
		second = SpeechBubbles.new()
		_layer(_sess.split.second.get_parent(), second)


static func _layer(under: Node, bubbles: SpeechBubbles) -> void:
	var l := CanvasLayer.new()
	l.layer = LAYER
	l.add_child(bubbles)
	under.add_child(l)


func _process(dt: float) -> void:
	var s := _sess
	var quiet := (
		s.camera == null
		or s.menus_freeze()
		or s.photo_mode.active
		or s.camera.overview.share() > 0.3
	)
	var cut := s.split != null and s.split.active
	_fill(
		main,
		s.camera,
		quiet,
		dt,
		Vector2(-s.split.normal.x, s.split.normal.y) if cut else Vector2.ZERO
	)
	if second != null:
		_fill(
			second,
			s.split.second,
			quiet or not cut,
			dt,
			Vector2(s.split.normal.x, -s.split.normal.y)
		)


func _fill(to: SpeechBubbles, cam: Camera3D, quiet: bool, dt: float, half: Vector2) -> void:
	to.half = half
	to.taken = panels(get_tree())
	to.show_all([] as Array[SpeechBubbles.Line] if quiet else lines(get_tree(), cam, half), dt)


## Where the HUD has something up now.
static func panels(tree: SceneTree) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for n in tree.get_nodes_in_group(HudSpots.PANELS):
		var c := n as Control
		if c != null and c.is_visible_in_tree():
			out.append(c.get_global_rect())
	return out


## Everything said that `cam` is near enough to hear and looks toward.
static func lines(
	tree: SceneTree, cam: Camera3D, half := Vector2.ZERO
) -> Array[SpeechBubbles.Line]:
	var out: Array[SpeechBubbles.Line] = []
	var mid := cam.get_viewport().get_visible_rect().size * 0.5
	for n in tree.get_nodes_in_group(Speech.GROUP):
		var s := n as Speech
		if s == null or s.text == "" or not s.is_visible_in_tree():
			continue
		var at := s.global_position
		var far := cam.global_position.distance_to(at)
		if not s.is_heard(far) or cam.is_position_behind(at):
			continue
		var line := SpeechBubbles.Line.new()
		line.from = cam.unproject_position(at)
		if half != Vector2.ZERO and (line.from - mid).dot(half) < 0.0:
			continue  # the other half's to show
		line.key = s.get_instance_id()
		line.text = s.atr(s.text)
		line.shape = s.kind as int as SpeechBubbles.Shape
		line.far = far
		line.yours = s.yours
		line.tint = s.tint
		out.append(line)
	return out
