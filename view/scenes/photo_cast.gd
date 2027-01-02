class_name PhotoCast
extends SceneCast
## The couple, their phone counting down, and the picture it took, held up for
## all to see when a dog is in it (PhotoScene).

const LENS := 1.24  # m, the phone's eye
const SHOT := Vector2i(360, 480)
const CARD := Vector2(1.05, 1.4)  # m
const CARD_UP := 2.75  # m over them
const EDGE := 0.07  # m of white round the picture
const SHOWN := 3.0  # s
const WHITE := Color("#fbf7ee")
const ONE := {"hair": 2, "top": 1, "top_color": 3, "bottoms": 2, "height": 3}
const OTHER := {"hair": 6, "top": 2, "top_color": 2, "bottoms": 3, "height": 1}
const FLASH := 0.16  # s

var card: Node3D
var _shot: SubViewport
var _count: Speech
var _says: Speech
var _light: OmniLight3D
var _beep: AudioStreamPlayer3D
var _click: AudioStreamPlayer3D
var _was := -1
var _number := 0
var _taken := 0


func draw(dt: float) -> void:
	var s: PhotoScene = world.scenes.all["photo"]
	_hush(_says, dt)
	if s.taken > _taken:
		_taken = s.taken
		_flash(s)
	if s.phase != _was:
		_was = s.phase
		_number = 0
	var counts := s.phase == PhotoScene.Phase.COUNT
	_count.visible = counts
	if counts:
		var n := PhotoScene.BEEPS - floori(s.t / PhotoScene.COUNT * PhotoScene.BEEPS)
		n = clampi(n, 1, PhotoScene.BEEPS)
		if n != _number:
			_number = n
			_count.text = str(n)
			_play(_beep)
	var looks := s.phase == PhotoScene.Phase.LOOK
	_light.visible = looks and s.t < FLASH
	card.visible = looks and s.bomber >= 0 and s.t > FLASH and s.t < SHOWN
	card.scale = Vector3.ONE * smoothstep(FLASH, FLASH + 0.25, s.t)
	for k in people.size():
		_pose(s, people[k], 1.0 if k == 0 else -1.0)
		people[k].tick(dt)


## `side` is the hand toward the other one: the right for the one on the left.
## Counted down, those two meet over their heads.
func _pose(s: PhotoScene, one: HumanBody, side: float) -> void:
	one.look_at_point = Vector3(0.0, LENS, -3.0)
	var near := Vector3(0.24, 0.84, 0.02)
	var far := Vector3(-0.24, 0.84, 0.02)
	match s.phase:
		PhotoScene.Phase.PLACES:  # hair, and a word about it
			one.expression = "easy"
			near = Vector3(0.14, 1.42, -0.12)
			one.look_at_point = Vector3(-side * 0.6, 1.3, -0.5)
		PhotoScene.Phase.COUNT:
			one.expression = "grin"
			near = Vector3(0.32, 1.62, -0.1)
		PhotoScene.Phase.LOOK:
			one.expression = "pleased" if s.bomber < 0 else "laugh"
			if s.bomber >= 0:
				_watch(one)
	one.leash_hand = near if side > 0.0 else Vector3(-far.x, far.y, far.z)
	one.other_hand = far if side > 0.0 else Vector3(-near.x, near.y, near.z)


func _flash(s: PhotoScene) -> void:
	_play(_click)
	if s.bomber < 0:
		return
	_shot.render_target_update_mode = SubViewport.UPDATE_ONCE
	_say(_says, "I el del mòbil també!" if s.human_too else "Mira el gos!")


func _build() -> void:
	var s: PhotoScene = world.scenes.all["photo"]
	var lens := s.places["phone"]
	var turn := facing(s.at, lens)
	for x: float in [-0.36, 0.36]:
		var at := s.at + Basis(Vector3.UP, turn) * Vector3(x, 0.0, 0.0)
		_person(at, turn, ONE if x < 0.0 else OTHER)
	_count = Speech.open(self, Speech.Kind.SOUND, "", lens + Vector3.UP * 1.5)
	_says = Speech.open(self, Speech.Kind.SAY, "", s.at + Vector3.UP * 1.75)
	_beep = _sound(CoastSynth.beeps(0.12, 1), lens, -6.0)
	_click = _sound(SkateSynth.pop(), lens, 0.0)
	_light = OmniLight3D.new()
	_light.light_energy = 5.0
	_light.omni_range = 6.0
	_light.position = lens + Vector3(0.0, LENS, 0.3)
	_light.visible = false
	add_child(_light)
	_shot = SubViewport.new()
	_shot.size = SHOT
	_shot.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_shot)
	var eye := Camera3D.new()
	eye.keep_aspect = Camera3D.KEEP_WIDTH
	eye.fov = rad_to_deg(2.0 * atan(PhotoScene.SLOPE * 1.15))
	eye.far = 120.0
	_shot.add_child(eye)
	var from := lens + Vector3.UP * LENS
	eye.transform = Transform3D(Basis.IDENTITY, from).looking_at(s.at + Vector3.UP * 0.85)
	_frame(s.at + Vector3.UP * CARD_UP)


## The picture in its white edge, facing whoever looks.
func _frame(at: Vector3) -> void:
	card = Node3D.new()
	card.position = at
	card.visible = false
	add_child(card)
	for white: bool in [true, false]:
		var quad := QuadMesh.new()
		quad.size = CARD + Vector2.ONE * EDGE * 2.0 if white else CARD
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.render_priority = 0 if white else 1
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if white:
			m.albedo_color = WHITE
		else:
			m.albedo_texture = _shot.get_texture()
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		card.add_child(mi)
