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
const BREED_ORDER: Array[String] = ["mutt", "corgi", "galgo", "bichon", "podenco"]
const BREEDS: Dictionary[String, Dictionary] = {
	"mutt":
	{
		"coat": Color("#c97e3d"),
		"ear": Color("#8e5222"),
		"scale": Vector3(1.0, 1.0, 1.0),
		"upright": false
	},
	"corgi":
	{
		"coat": Color("#d9742b"),
		"ear": Color("#f5ebd8"),
		"scale": Vector3(1.08, 0.78, 1.18),
		"upright": true
	},
	"galgo":
	{
		"coat": Color("#c8ad84"),
		"ear": Color("#7d684a"),
		"scale": Vector3(0.82, 1.24, 1.18),
		"upright": false
	},
	"bichon":
	{
		"coat": Color("#f4f1ea"),
		"ear": Color("#e4dfd5"),
		"scale": Vector3(1.08, 0.92, 0.92),
		"upright": false
	},
	"podenco":
	{
		"coat": Color("#b8542e"),
		"ear": Color("#8c381c"),
		"scale": Vector3(0.94, 1.12, 1.08),
		"upright": true
	},
}

var breed_name := "mutt"
var breed_names: Array[String] = []
var _world: SimWorld
var _dogs: Array[Node3D] = []
var _dog_coats: Array[StandardMaterial3D] = []
var _dog_ear_mats: Array[StandardMaterial3D] = []
var _dog_scales: Array[Vector3] = []
var _dog_upright: PackedByteArray = []
var _dog_tails: Array[Node3D] = []
var _dog_legs: Array[Array] = []
var _dog_ears: Array[Array] = []
var _humans: Array[Node3D] = []
var _human_mats: Array[StandardMaterial3D] = []
var _human_legs: Array[Array] = []
var _human_arms: Array[Array] = []
var _human_phones: Array[MeshInstance3D] = []
var _phone_mats: Array[StandardMaterial3D] = []
var _human_bubbles: Array[Label3D] = []
var _prev: PackedVector3Array = []
var _prev_facing: PackedVector3Array = []
var _gait := 0.0
var _dog_phase: PackedFloat64Array = []
var _human_phase: PackedFloat64Array = []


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
	_gait += 0.12
	var i := 0
	for k in _world.dogs.size():
		var d := _world.dogs[k]
		var pos := _prev[i].lerp(d.position, alpha)
		var spd := Vector2(d.velocity.x, d.velocity.z).length()
		if k >= _dog_phase.size():
			_dog_phase.append(0.0)
		if spd > 0.25 and not d.planted:
			_dog_phase[k] += spd * 0.055
		var bob := absf(sin(_dog_phase[k])) * minf(spd * 0.014, 0.06) if not d.planted else 0.0
		pos.y += bob
		if d.planted:
			pos.y -= DOG_PLANT_DROP
		_place(_dogs[k], pos, _prev_facing[i].slerp(d.facing, alpha))
		if k < _dog_scales.size():
			_dogs[k].scale = _dog_scales[k]
		if k < _dog_tails.size():
			var wag_speed := 1.6 if spd > 0.5 else 0.7
			_dog_tails[k].rotation.y = sin(_gait * wag_speed + float(k)) * 0.5
		if k < _dog_legs.size():
			_animate_dog_limbs(k, spd, d.planted)
		if _world.business != null:
			_pose(_dogs[k], _world.business.act[k])
		i += 1
	for k in _world.humans.size():
		var h := _world.humans[k]
		var hpos := _prev[i].lerp(h.position, alpha)
		_place(_humans[k], hpos, _prev_facing[i].slerp(h.facing, alpha))
		if k >= _human_phase.size():
			_human_phase.append(0.0)
		var hspd := (
			Vector2(h.position.x - _prev[i].x, h.position.z - _prev[i].z).length() / SimClock.DT
		)
		if hspd > 0.15:
			_human_phase[k] += hspd * 0.048
		if k < _human_legs.size():
			_animate_human_limbs(k, hspd)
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
	var coat := _material(color)
	var ear_mat := _material(color.darkened(0.28))
	_dog_coats.append(coat)
	_dog_ear_mats.append(ear_mat)
	_dog_scales.append(Vector3.ONE)
	_dog_upright.append(0)
	breed_names.append("mutt")
	var dark_mat := _material(Color("#1a1918"))
	var collar_mat := _material(Color("#ffb020") if _dogs.is_empty() else Color("#1fc9b7"))
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = DOG_RADIUS
	cap.height = DOG_LENGTH
	body.mesh = cap
	body.material_override = coat
	body.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.UP * (DOG_RADIUS + 0.14))
	root.add_child(body)
	# Four stubby toy-town legs pivoted at the hip/shoulder for trot/gallop gait
	var legs: Array[Node3D] = []
	for lx: float in [-0.12, 0.12]:
		for lz: float in [-0.2, 0.2]:
			var pivot := Node3D.new()
			pivot.position = Vector3(lx, 0.24, lz)
			var leg := MeshInstance3D.new()
			var lc := CylinderMesh.new()
			lc.top_radius = 0.055
			lc.bottom_radius = 0.045
			lc.height = 0.24
			leg.mesh = lc
			leg.material_override = coat
			leg.position = Vector3(0.0, -0.12, 0.0)
			pivot.add_child(leg)
			root.add_child(pivot)
			legs.append(pivot)
	_dog_legs.append(legs)
	# Collar + gold tag
	var collar := MeshInstance3D.new()
	var cmesh := CylinderMesh.new()
	cmesh.top_radius = DOG_RADIUS * 0.92
	cmesh.bottom_radius = DOG_RADIUS * 0.96
	cmesh.height = 0.07
	collar.mesh = cmesh
	collar.material_override = collar_mat
	collar.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.40, -0.26))
	root.add_child(collar)
	# Head + snout + nose + eyes + floppy ears
	var head := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = DOG_RADIUS * 0.85
	ball.height = DOG_RADIUS * 1.65
	head.mesh = ball
	head.material_override = coat
	head.position = Vector3(0.0, 0.52, -0.38)
	root.add_child(head)
	var snout := MeshInstance3D.new()
	var sbox := BoxMesh.new()
	sbox.size = Vector3(0.14, 0.12, 0.16)
	snout.mesh = sbox
	snout.material_override = coat
	snout.position = Vector3(0.0, 0.48, -0.54)
	root.add_child(snout)
	var nose := MeshInstance3D.new()
	var nball := SphereMesh.new()
	nball.radius = 0.04
	nball.height = 0.08
	nose.mesh = nball
	nose.material_override = dark_mat
	nose.position = Vector3(0.0, 0.50, -0.62)
	root.add_child(nose)
	var ears: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var eb := SphereMesh.new()
		eb.radius = 0.028
		eb.height = 0.056
		eye.mesh = eb
		eye.material_override = dark_mat
		eye.position = Vector3(side * 0.08, 0.56, -0.52)
		root.add_child(eye)
		var ear := MeshInstance3D.new()
		var ebox := BoxMesh.new()
		ebox.size = Vector3(0.07, 0.18, 0.11)
		ear.mesh = ebox
		ear.material_override = ear_mat
		ear.position = Vector3(side * 0.18, 0.52, -0.34)
		ear.rotation.z = side * 0.25
		root.add_child(ear)
		ears.append(ear)
	_dog_ears.append(ears)
	# Wagging tail
	var tail := Node3D.new()
	tail.position = Vector3(0.0, 0.44, 0.34)
	var tmesh := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.035
	tc.bottom_radius = 0.055
	tc.height = 0.28
	tmesh.mesh = tc
	tmesh.material_override = ear_mat
	tmesh.position = Vector3(0.0, 0.1, 0.08)
	tmesh.rotation.x = 0.65
	tail.add_child(tmesh)
	root.add_child(tail)
	_dog_tails.append(tail)
	add_child(root)
	return root


func _human_body(color: Color) -> Node3D:
	var root := Node3D.new()
	var body_mat := _material(color)
	_human_mats.append(body_mat)
	var pants_mat := _material(Color("#2a3548"))
	var skin_mat := _material(Color("#e8c39e"))
	var hair_mat := _material(Color("#3a2820"))
	var shoe_mat := _material(Color("#f0ece4"))
	# Legs pivoted at hip (y=0.78) with sneakers
	var hlegs: Array[Node3D] = []
	for lx: float in [-0.11, 0.11]:
		var pivot := Node3D.new()
		pivot.position = Vector3(lx, 0.78, 0.0)
		var leg := MeshInstance3D.new()
		var lc := CylinderMesh.new()
		lc.top_radius = 0.095
		lc.bottom_radius = 0.08
		lc.height = 0.74
		leg.mesh = lc
		leg.material_override = pants_mat
		leg.position = Vector3(0.0, -0.37, 0.0)
		pivot.add_child(leg)
		var shoe := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.13, 0.08, 0.22)
		shoe.mesh = sb
		shoe.material_override = shoe_mat
		shoe.position = Vector3(0.0, -0.74, -0.04)
		pivot.add_child(shoe)
		root.add_child(pivot)
		hlegs.append(pivot)
	_human_legs.append(hlegs)
	# Jacket arms pivoted at shoulder (left raised toward phone, right swings)
	var harms: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var apivot := Node3D.new()
		apivot.position = Vector3(side * 0.30, 1.32, 0.0)
		var arm := MeshInstance3D.new()
		var ac := CylinderMesh.new()
		ac.top_radius = 0.07
		ac.bottom_radius = 0.06
		ac.height = 0.52
		arm.mesh = ac
		arm.material_override = body_mat
		arm.position = Vector3(0.0, -0.24, 0.0)
		apivot.add_child(arm)
		root.add_child(apivot)
		harms.append(apivot)
	_human_arms.append(harms)
	# Jacket torso
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = HUMAN_RADIUS
	cap.height = 0.82
	body.mesh = cap
	body.material_override = body_mat
	body.position = Vector3(0.0, 1.08, 0.0)
	root.add_child(body)
	# Head + hair cap
	var head := MeshInstance3D.new()
	var hball := SphereMesh.new()
	hball.radius = 0.21
	hball.height = 0.42
	head.mesh = hball
	head.material_override = skin_mat
	head.position = Vector3(0.0, 1.62, 0.0)
	root.add_child(head)
	var hair := MeshInstance3D.new()
	var hair_ball := SphereMesh.new()
	hair_ball.radius = 0.22
	hair_ball.height = 0.28
	hair.mesh = hair_ball
	hair.material_override = hair_mat
	hair.position = Vector3(0.0, 1.70, 0.03)
	root.add_child(hair)
	# Glowing smartphone held out in front
	var phone := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.09, 0.16, 0.022)
	phone.mesh = box
	var pmat := _material(PHONE_COLOR)
	pmat.emission_enabled = true
	pmat.emission = Color("#b8dcff")
	pmat.emission_energy_multiplier = 0.65
	phone.material_override = pmat
	phone.position = Vector3.UP * 1.28 + Vector3.FORWARD * (HUMAN_RADIUS + 0.14)
	phone.rotation.x = -0.35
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


func _animate_dog_limbs(k: int, spd: float, planted: bool) -> void:
	var amp := 0.0 if (planted or spd < 0.2) else clampf(spd * 0.14, 0.15, 0.65)
	var s := sin(_dog_phase[k]) * amp
	var legs: Array = _dog_legs[k]
	if legs.size() == 4:
		# Diagonal trot: FL (0) & BR (3) together, BL (1) & FR (2) opposite
		var l0: Node3D = legs[0]
		var l1: Node3D = legs[1]
		var l2: Node3D = legs[2]
		var l3: Node3D = legs[3]
		l0.rotation.x = s
		l3.rotation.x = s
		l1.rotation.x = -s
		l2.rotation.x = -s
	if k < _dog_ears.size():
		var ears: Array = _dog_ears[k]
		var flap := absf(sin(_dog_phase[k])) * amp * 0.45
		if ears.size() == 2:
			var e0: Node3D = ears[0]
			var e1: Node3D = ears[1]
			var up := k < _dog_upright.size() and _dog_upright[k] == 1
			if up:
				e0.position.y = 0.68
				e1.position.y = 0.68
				e0.rotation.z = 0.14 + flap * 0.5
				e1.rotation.z = -0.14 - flap * 0.5
			else:
				e0.position.y = 0.52
				e1.position.y = 0.52
				e0.rotation.z = -0.25 - flap
				e1.rotation.z = 0.25 + flap


## Sets dog `pair_idx`'s visual breed/coat (mutt, corgi, galgo, bichon, podenco).
func set_breed(bname: String, pair_idx := 0) -> String:
	var key := bname.to_lower()
	if not BREEDS.has(key):
		key = "mutt"
	if pair_idx == 0:
		breed_name = key
	if pair_idx < breed_names.size():
		breed_names[pair_idx] = key
	if pair_idx < _dog_coats.size():
		var spec: Dictionary = BREEDS[key]
		var coat_col: Color = spec["coat"]
		var ear_col: Color = spec["ear"]
		var sc: Vector3 = spec["scale"]
		var up: bool = spec["upright"]
		_dog_coats[pair_idx].albedo_color = coat_col
		_dog_ear_mats[pair_idx].albedo_color = ear_col
		_dog_scales[pair_idx] = sc
		_dog_upright[pair_idx] = 1 if up else 0
		_dogs[pair_idx].scale = sc
	return key


func cycle_breed(pair_idx := 0) -> String:
	var current := breed_names[pair_idx] if pair_idx < breed_names.size() else breed_name
	var idx := BREED_ORDER.find(current)
	var next_name := BREED_ORDER[(idx + 1) % BREED_ORDER.size()]
	return set_breed(next_name, pair_idx)


## A body for a scene with no sim (a cutscene, docs/specs/cutscenes.md);
## the caller places it and calls `stride` each frame.
func add_body(dog: bool, color: Color) -> Node3D:
	var n := _dog_body(color) if dog else _human_body(color)
	(_dogs if dog else _humans).append(n)
	(_dog_phase if dog else _human_phase).append(0.0)
	return n


## Swings body k's legs for `speed` m/s; `sit` folds a human's legs forward.
func stride(dog: bool, k: int, speed: float, sit := false) -> void:
	if dog:
		_dog_phase[k] += speed * 0.055
		_animate_dog_limbs(k, speed, false)
	else:
		_human_phase[k] += speed * 0.048
		_animate_human_limbs(k, speed)
		for leg: Node3D in _human_legs[k]:
			leg.rotation.x = PI * 0.5 if sit else leg.rotation.x


func _animate_human_limbs(k: int, spd: float) -> void:
	var amp := 0.0 if spd < 0.15 else clampf(spd * 0.32, 0.12, 0.52)
	var s := sin(_human_phase[k]) * amp
	var legs: Array = _human_legs[k]
	if legs.size() == 2:
		var l0: Node3D = legs[0]
		var l1: Node3D = legs[1]
		l0.rotation.x = s
		l1.rotation.x = -s
	if k < _human_arms.size():
		var arms: Array = _human_arms[k]
		if arms.size() == 2:
			# Left arm holds phone forward; right arm swings naturally opposite left leg
			var a0: Node3D = arms[0]
			var a1: Node3D = arms[1]
			a0.rotation.x = 0.75 + s * 0.12
			a1.rotation.x = -s * 0.7


static func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.7
	return m
