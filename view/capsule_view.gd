class_name CapsuleView
extends Node3D
## Stand-in bodies: a capsule per dog (lying along her facing) and per human
## (upright, a phone held out in front). Reads the sim and never writes it.
## Positions are interpolated between the last two sim ticks, so motion is
## smooth at any frame rate (SimClock.alpha()).

const DOG_COLORS: Array[Color] = [Color("#b0713f"), Color("#3f3a36")]
const HUMAN_COLORS: Array[Color] = [Color("#3f6b8a"), Color("#8a3f5c")]
const WARN_COLOR := Color("#f5a524")
const YANK_COLOR := Color("#e5484d")
const WHIRL_COLOR := Color("#9b5de5")
const FLUNG_COLOR := Color("#f15bb5")
const FALLEN_COLOR := Color("#c94a57")
const TELEGRAPH_COLOR := Color("#ffd166")
const WHIRL_LEAN := 0.45  # rad outward lean while whirling
const FLUNG_LEAN := 0.55  # rad forward lean while flung
const HUNCH_LEAN := 0.18  # rad forward lean over the phone
const STUMBLE_LEAN := -0.35  # rad backward stagger on a bonk
const PHONE_COLOR := Color("#e8eef2")
const BUBBLE_HEIGHT := 2.3  # m above the human's feet
const BUBBLE_FONT := 42
const BUBBLE_OUTLINE := 12
const BUBBLE_PIXEL := 0.008
const BUBBLE_COLOR := Color("#f6f2e8")
const BUBBLE_WARN := Color("#ffd166")
const BUBBLE_OUTLINE_COLOR := Color("#12151f")
const DOG_RADIUS := 0.22
const DOG_LENGTH := 0.75
const DOG_PLANT_DROP := 0.07  # m, crouch when planted
## Dog business poses (docs/specs/dog-business.md, item 6): the nose dips to
## sniff and dig, the body tips to one side to mark.
const NOSE_DIP := 0.3  # rad
const DIG_DIP := 0.45  # rad
const MARK_TIP := 0.35  # rad
const HUMAN_RADIUS := 0.28

var _world: SimWorld
var _dogs: Array[Node3D] = []
var _humans: Array[Node3D] = []
var _human_mats: Array[StandardMaterial3D] = []
var _human_phones: Array[MeshInstance3D] = []
var _phone_mats: Array[StandardMaterial3D] = []
var _human_bubbles: Array[Label3D] = []
var _prev: PackedVector3Array = []
var _prev_facing: PackedVector3Array = []


func bind(world: SimWorld) -> void:
	_world = world
	for i in world.dogs.size():
		_dogs.append(_dog_body(DOG_COLORS[i % DOG_COLORS.size()]))
	for i in world.humans.size():
		_humans.append(_human_body(HUMAN_COLORS[i % HUMAN_COLORS.size()]))
	before_step()


## Call before each sim step: remembers where everything was.
func before_step() -> void:
	_prev.clear()
	_prev_facing.clear()
	for d in _world.dogs:
		_prev.append(d.position)
		_prev_facing.append(d.facing)
	for h in _world.humans:
		_prev.append(h.position)
		_prev_facing.append(h.facing)


func draw(alpha: float) -> void:
	var i := 0
	for k in _world.dogs.size():
		var d := _world.dogs[k]
		var pos := _prev[i].lerp(d.position, alpha)
		if d.planted:
			pos.y -= DOG_PLANT_DROP
		_place(_dogs[k], pos, _prev_facing[i].slerp(d.facing, alpha))
		if _world.business != null:
			_pose(_dogs[k], _world.business.act[k])
		i += 1
	for k in _world.humans.size():
		var h := _world.humans[k]
		_place(_humans[k], _prev[i].lerp(h.position, alpha), _prev_facing[i].slerp(h.facing, alpha))
		var base := HUMAN_COLORS[k % HUMAN_COLORS.size()]
		var col := base
		if k < _world.whirls.size() and _world.whirls[k].is_active():
			var ws := _world.whirls[k].state
			if ws == WhirlSim.State.WHIRLING:
				col = WHIRL_COLOR
				_humans[k].basis = (
					_humans[k].basis
					* Basis(Vector3.FORWARD, -WHIRL_LEAN * _world.whirls[k].spin_dir)
				)
			else:
				col = FLUNG_COLOR
				_humans[k].basis = _humans[k].basis * Basis(Vector3.RIGHT, -FLUNG_LEAN)
		elif k < _world.tugs.size():
			var st := _world.tugs[k].state
			if st == TugSim.Conv.YANK:
				col = YANK_COLOR
			elif st == TugSim.Conv.WARN:
				col = WARN_COLOR
		if k < _world.autopilots.size():
			col = _draw_autopilot(k, _world.autopilots[k], col)
		_human_mats[k].albedo_color = col
		i += 1


func _draw_autopilot(k: int, ap: HumanAutopilot, col: Color) -> Color:
	var phone := _human_phones[k]
	var pmat := _phone_mats[k]
	var base_phone := Vector3.UP * 1.3 + Vector3.FORWARD * (HUMAN_RADIUS + 0.12)
	phone.position = base_phone
	pmat.albedo_color = YANK_COLOR if ap.phone_broken else PHONE_COLOR
	if ap.is_telegraphing() or ap.bump_warn:
		phone.position = base_phone + Vector3.UP * 0.18
		pmat.albedo_color = TELEGRAPH_COLOR
	match ap.state:
		HumanAutopilot.State.STOP, HumanAutopilot.State.CALL:
			_humans[k].basis = _humans[k].basis * Basis(Vector3.RIGHT, HUNCH_LEAN)
		HumanAutopilot.State.SELFIE, HumanAutopilot.State.SIGNAL:
			phone.position = Vector3.UP * 1.9 + Vector3.FORWARD * (HUMAN_RADIUS + 0.16)
		HumanAutopilot.State.STUMBLE:
			_humans[k].basis = _humans[k].basis * Basis(Vector3.RIGHT, STUMBLE_LEAN)
			col = WARN_COLOR
		HumanAutopilot.State.FALLEN:
			_humans[k].position.y += HUMAN_RADIUS
			_humans[k].basis = _humans[k].basis * Basis(Vector3.RIGHT, PI * 0.5)
			col = FALLEN_COLOR
	var bubble := _human_bubbles[k]
	var text := callout_of(ap)
	bubble.visible = text != ""
	if bubble.visible:
		bubble.text = text
		var warn := ap.is_telegraphing() or ap.bump_warn or ap.state == HumanAutopilot.State.STUMBLE
		bubble.modulate = YANK_COLOR if ap.is_fallen() else (BUBBLE_WARN if warn else BUBBLE_COLOR)
		bubble.position = _humans[k].position + Vector3.UP * BUBBLE_HEIGHT
	return col


static func callout_of(ap: HumanAutopilot) -> String:
	if ap.is_fallen():
		return "Phone broken!"
	if ap.state == HumanAutopilot.State.STUMBLE:
		return "Bonk!"
	if ap.bump_warn:
		return "Watch out!"
	if ap.is_telegraphing():
		match ap.pending:
			HumanAutopilot.State.STOP:
				return "Ring-ring..."
			HumanAutopilot.State.TURN:
				return "Typing..."
			HumanAutopilot.State.SELFIE:
				return "Selfie time..."
			HumanAutopilot.State.DASH:
				return "Ooh..."
			HumanAutopilot.State.SIGNAL:
				return "No signal..."
			HumanAutopilot.State.CALL:
				return "Hello?..."
	match ap.state:
		HumanAutopilot.State.STOP:
			return "Texting"
		HumanAutopilot.State.TURN:
			return "Typing"
		HumanAutopilot.State.SELFIE:
			return "Selfie!"
		HumanAutopilot.State.DASH:
			return "Ooh!"
		HumanAutopilot.State.SIGNAL:
			return "No signal"
		HumanAutopilot.State.CALL:
			return "On a call"
	return ""


static func _pose(n: Node3D, act: int) -> void:
	match act:
		DogBusiness.Act.SNIFF:
			n.basis = n.basis * Basis(Vector3.RIGHT, -NOSE_DIP)
		DogBusiness.Act.DIG:
			n.basis = n.basis * Basis(Vector3.RIGHT, -DIG_DIP)
		DogBusiness.Act.MARK:
			n.basis = n.basis * Basis(Vector3.FORWARD, MARK_TIP)


## Interpolated position of a dog, for the camera.
func dog_position(index: int) -> Vector3:
	return _dogs[index].position


static func _place(n: Node3D, at: Vector3, facing: Vector3) -> void:
	n.position = at
	var flat := Vector3(facing.x, 0.0, facing.z)
	if flat.length_squared() > 1e-6:
		n.basis = Basis.looking_at(flat.normalized(), Vector3.UP)


func _dog_body(color: Color) -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = DOG_RADIUS
	cap.height = DOG_LENGTH
	body.mesh = cap
	body.material_override = _material(color)
	# Lying along -z, the direction Basis.looking_at faces.
	body.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.UP * (DOG_RADIUS + 0.05))
	root.add_child(body)
	var head := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = DOG_RADIUS * 0.8
	ball.height = DOG_RADIUS * 1.6
	head.mesh = ball
	head.material_override = body.material_override
	head.position = Vector3.UP * DOG_RADIUS * 2.0 + Vector3.FORWARD * DOG_LENGTH * 0.5
	root.add_child(head)
	add_child(root)
	return root


func _human_body(color: Color) -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = HUMAN_RADIUS
	cap.height = HumanSim.HEIGHT
	body.mesh = cap
	var body_mat := _material(color)
	body.material_override = body_mat
	_human_mats.append(body_mat)
	body.position = Vector3.UP * HumanSim.HEIGHT * 0.5
	root.add_child(body)
	var phone := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.08, 0.15, 0.02)
	phone.mesh = box
	var pmat := _material(PHONE_COLOR)
	phone.material_override = pmat
	phone.position = Vector3.UP * 1.3 + Vector3.FORWARD * (HUMAN_RADIUS + 0.12)
	root.add_child(phone)
	_human_phones.append(phone)
	_phone_mats.append(pmat)
	var bubble := Label3D.new()
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.no_depth_test = true
	bubble.font_size = BUBBLE_FONT
	bubble.outline_size = BUBBLE_OUTLINE
	bubble.pixel_size = BUBBLE_PIXEL
	bubble.modulate = BUBBLE_COLOR
	bubble.outline_modulate = BUBBLE_OUTLINE_COLOR
	bubble.visible = false
	add_child(bubble)
	_human_bubbles.append(bubble)
	add_child(root)
	return root


static func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.7
	return m
