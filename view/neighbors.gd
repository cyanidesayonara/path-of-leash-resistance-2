class_name Neighbors
extends Node3D
## Somebody comes out on a balcony you can see every so often (docs/specs/
## street-life.md, Neighbors): waters the plants, shakes a cloth out over the
## street or says hello to the dog, and goes in again. Nobody does in the rain.
## Reads the world, never writes it.

enum Act { WATER, SHAKE, HELLO }

const PEOPLE := 2  # who take turns, so that nobody is seen twice running
const GAP := Vector2(7.0, 13.0)  # s between one and the next
const NEAR := Vector2(4.0, 24.0)  # m from the dog
const PICK := 6  # one of this many nearest
const HIGH := 7.5  # m, no balcony over that: nobody looks up there
const FACING := 0.25  # how squarely the balcony faces the camera, at least
const STEP_OUT := 0.7  # s through the door
const LASTS := 5.0  # s outside
const IN_AT := -0.35  # m, behind the wall
const OUT_AT := 0.2  # m, at the rail
const DROPS := 16
const GRAVITY := 9.8
const FALL_EVERY := 0.09  # s between two drops
const PATCH_DRIES := 30.0  # s
const PATCH := 0.9  # m
const SPOUT := Vector3(0.0, -0.03, -0.27)  # from the can's middle
const HELLOS: Array[String] = ["Hola!", "Hola, maco!", "Hola, bitxo!", "Ei, guapo!"]
const TIN := Color("#5f8f86")
const WATER_COLOR := Color("#cfe6ee")
const CRUMB := Color("#e8d6b0")
const CLOTHS: Array[Color] = [Color("#c94c42"), Color("#f0e6d2"), Color("#3f6fa8")]

var balconies: Array[Transform3D] = []
var people: Array[HumanBody] = []
var who := 0
var act := Act.WATER
var at := Transform3D.IDENTITY
var t := -1.0  # s since they came to the door, under 0 while nobody is out
var wait := 4.0

var _rng := RandomNumberGenerator.new()
var _grid: SolidGrid
var _can: Node3D
var _cloth: MeshInstance3D
var _drops: MultiMeshInstance3D
var _patch: MeshInstance3D
var _patch_age := INF
var _says: Label3D
var _street := 0.0


## Finds the balconies of `city` (GreyboxBuilder.build's).
func bind(layout: Layout, city: Node3D) -> void:
	_rng.seed = absi(layout.style.hash()) + 5
	balconies.clear()
	_grid = SolidGrid.new(layout.solids)
	for mm: MultiMeshInstance3D in city.find_children(
		"Balconies", "MultiMeshInstance3D", true, false
	):
		var home := mm.transform
		var up := mm.get_parent()
		while up != city and up is Node3D:
			home = (up as Node3D).transform * home
			up = up.get_parent()
		for i in mm.multimesh.instance_count:
			balconies.append(home * MeshSpots.at(mm.multimesh, i))
	if balconies.is_empty() or not people.is_empty():
		return
	for i in PEOPLE:
		var one := HumanBody.new()
		add_child(one)
		one.build(HumanLook.rolled(HumanLook.usual(i), _rng))
		one.empty_hands()
		one.visible = false
		people.append(one)
	_things()


func update(dt: float, dogs: PackedVector3Array, raining := false) -> void:
	if people.is_empty() or dogs.is_empty():
		return
	_patch_age += dt
	_patch.visible = _patch_age < PATCH_DRIES
	if _patch.visible:
		var mat: StandardMaterial3D = _patch.material_override
		mat.albedo_color.a = 0.5 * (1.0 - _patch_age / PATCH_DRIES)
	if t < 0.0:
		wait -= dt
		if wait <= 0.0 and not raining:
			_come_out(dogs[0], get_viewport().get_camera_3d() if is_inside_tree() else null)
		return
	t += dt
	var over := t > STEP_OUT * 2.0 + LASTS
	people[who].visible = not over
	if over:
		t = -1.0
		wait = _rng.randf_range(GAP.x, GAP.y)
	_play(dogs[0], dt)


## The next one, on some balcony near `dog` that `eye` sees the front of.
func _come_out(dog: Vector3, eye: Camera3D) -> void:
	wait = 1.0  # nowhere to be seen from here: look again soon
	var seen: Array[Transform3D] = []
	for b in balconies:
		if can_be_seen(b, dog, eye):
			seen.append(b)
	if seen.is_empty():
		return
	seen.sort_custom(
		func(a: Transform3D, b: Transform3D) -> bool:
			return a.origin.distance_squared_to(dog) < b.origin.distance_squared_to(dog)
	)
	who = (who + 1) % people.size()
	begin(seen[_rng.randi() % mini(seen.size(), PICK)], _rng.randi() % Act.size() as Act)


func begin(balcony: Transform3D, what: Act) -> void:
	at = balcony
	act = what
	t = 0.0
	_street = Collide.floor_near(_grid, at * Vector3(0.0, 0.0, 1.0), -INF)
	_says.text = HELLOS[_rng.randi() % HELLOS.size()]
	var cloth: StandardMaterial3D = _cloth.material_override
	cloth.albedo_color = CLOTHS[_rng.randi() % CLOTHS.size()]


static func can_be_seen(b: Transform3D, dog: Vector3, eye: Camera3D) -> bool:
	var flat := Vector2(b.origin.x - dog.x, b.origin.z - dog.z).length()
	if flat < NEAR.x or flat > NEAR.y or b.origin.y - dog.y > HIGH or b.origin.y < dog.y:
		return false
	if eye == null:
		return true
	var way := (eye.global_position - b.origin).normalized()
	var head := b.origin + Vector3.UP * 1.2
	return b.basis.z.normalized().dot(way) > FACING and eye.is_position_in_frustum(head)


func _play(dog: Vector3, dt: float) -> void:
	var one := people[who]
	var inside := clampf(1.0 - t / STEP_OUT, 0.0, 1.0)
	inside = maxf(inside, clampf((t - STEP_OUT - LASTS) / STEP_OUT, 0.0, 1.0))
	var z := lerpf(OUT_AT, IN_AT, smoothstep(0.0, 1.0, inside))
	var floor_at := FacadeDetails.SLAB_T
	one.transform = at * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, floor_at, z))
	one.mood = HumanBody.Mood.STOP
	one.speed = 0.8 if inside > 0.0 else 0.0
	one.eyes_up = true
	one.expression = "grin" if act == Act.HELLO else "soft"
	var busy := one.visible and inside <= 0.0
	var since := t - STEP_OUT
	one.look_at_point = Vector3.INF
	if act == Act.HELLO:
		one.look_at_point = one.transform.affine_inverse() * (dog + Vector3.UP * 0.4)
	_hands(one, since)
	one.tick(dt)
	_can.visible = one.visible and act == Act.WATER
	_cloth.visible = one.visible and act == Act.SHAKE
	_says.visible = busy and act == Act.HELLO and since < 2.4
	_says.position = one.transform * Vector3(0.0, 1.75, 0.0)
	var from := one.transform * (one.leash_hand + SPOUT)
	if act == Act.SHAKE:
		from = one.transform * Vector3(0.0, 0.75, -0.5)
	_fall(from, since, busy and act != Act.HELLO)
	if busy and act == Act.WATER and since > 0.5:
		_patch.position = Vector3(from.x, _street + 0.012, from.z)
		_patch_age = 0.0


## Where both hands are, `since` they reached the rail, and what is in them.
func _hands(one: HumanBody, since: float) -> void:
	var rail := FacadeDetails.RAIL_H + 0.1
	one.other_hand = Vector3(-0.2, rail, -0.27)
	match act:
		Act.WATER:
			one.leash_hand = Vector3(0.12 + 0.12 * sin(since * 1.1), rail + 0.08, -0.36)
			_can.transform = one.transform * Transform3D(Basis(Vector3.RIGHT, -0.5), one.leash_hand)
		Act.SHAKE:
			var flap := sin(since * 11.0) * smoothstep(0.0, 0.4, since)
			one.leash_hand = Vector3(0.2, rail + 0.12 + 0.08 * flap, -0.36)
			one.other_hand = Vector3(-0.2, rail + 0.12 + 0.08 * flap, -0.36)
			var hung := Basis(Vector3.RIGHT, 0.35 + 0.5 * sin(since * 11.0 - 1.2))
			_cloth.transform = (
				one.transform * Transform3D(hung, Vector3(0.0, rail + 0.12 + 0.08 * flap, -0.4))
			)
		Act.HELLO:
			one.leash_hand = Vector3(0.3 + 0.1 * sin(since * 9.0), 1.42, -0.12)


## Drops from the can or crumbs from the cloth, down to the street.
func _fall(from: Vector3, since: float, on: bool) -> void:
	_drops.visible = on
	if not on:
		return
	var mat: StandardMaterial3D = _drops.material_override
	mat.albedo_color = WATER_COLOR if act == Act.WATER else CRUMB
	var span := DROPS * FALL_EVERY
	for i in DROPS:
		var age := fposmod(since - i * FALL_EVERY, span)
		var p := from + Vector3.DOWN * 0.5 * GRAVITY * age * age
		p += at.basis.z * age * (0.35 if act == Act.WATER else 0.7)
		p += at.basis.x * 0.05 * sin(i * 2.4) * (1.0 + age * 5.0 * float(act == Act.SHAKE))
		var there := p.y > _street and since > age and (act == Act.WATER or i % 3 == 0)
		var size := Vector3(1.0, 1.0 + 2.5 * age * float(act == Act.WATER), 1.0)
		MeshSpots.put(_drops.multimesh, i, Transform3D(Basis.from_scale(size * float(there)), p))


func _things() -> void:
	var tin := SkinMesh.flat(TIN, 0.4)
	_can = Node3D.new()
	Carved.limb(_can, Vector3(0.0, -0.13, 0.0), Vector3(0.0, 0.0, 0.0), 0.075, 0.06, tin)
	Carved.limb(_can, Vector3(0.0, -0.1, -0.05), SPOUT, 0.018, 0.012, tin)
	Carved.ball(_can, Vector3(0.032, 0.02, 0.032), SPOUT, tin)
	Carved.weld(_can)
	add_child(_can)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(0.46, 0.6)
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.center_offset = Vector3(0.0, -0.3, 0.0)
	var cotton := SkinMesh.flat(CLOTHS[0], 0.95)
	cotton.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cloth = SkinMesh.part(self, sheet, cotton)
	var drop := SphereMesh.new()
	drop.radius = 0.03
	drop.height = 0.06
	drop.radial_segments = 6
	drop.rings = 3
	_drops = MultiMeshInstance3D.new()
	_drops.multimesh = MultiMesh.new()
	_drops.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_drops.multimesh.mesh = drop
	_drops.multimesh.instance_count = DROPS
	_drops.material_override = SkinMesh.flat(WATER_COLOR, 0.2)
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drops)
	var round_off := GradientTexture2D.new()
	round_off.fill = GradientTexture2D.FILL_RADIAL
	round_off.fill_from = Vector2.ONE * 0.5
	round_off.fill_to = Vector2(0.5, 0.0)
	round_off.width = 32
	round_off.height = 32
	var ramp := Gradient.new()
	ramp.set_color(0, Color.WHITE)
	ramp.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	ramp.add_point(0.6, Color.WHITE)
	round_off.gradient = ramp
	var wet := StandardMaterial3D.new()
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.albedo_texture = round_off
	wet.albedo_color = Color(0.09, 0.08, 0.08, 0.5)
	wet.roughness = 0.25
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * PATCH
	_patch = SkinMesh.part(self, quad, wet)
	_patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_says = Label3D.new()
	_says.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_says.no_depth_test = true
	_says.font_size = CapsuleView.BUBBLE_FONT
	_says.outline_size = CapsuleView.BUBBLE_OUTLINE
	_says.pixel_size = CapsuleView.BUBBLE_PIXEL * 0.8
	_says.outline_modulate = CapsuleView.BUBBLE_OUTLINE_COLOR
	add_child(_says)
	for thing: Node3D in [_can, _cloth, _drops, _patch, _says]:
		thing.visible = false
