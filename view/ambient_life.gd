class_name AmbientLife
extends Node3D
## Golden-scene ambient life (backlog 38, docs/ART_DIRECTION.md): circling
## Mediterranean swifts high over the plazas and sunlit plane-tree pollen motes
## drifting through the air (a MultiMesh each), Tofu on her
## bench, the carousel's dogs going round, neighbors on their balconies and a
## surprise now and then.

const SWIFT_COUNT := 12
const MOTE_COUNT := 48
const SWIFT_MIN_Y := 11.5  # m
const SWIFT_MAX_Y := 17.5  # m
const MOTE_MIN_Y := 0.8  # m
const MOTE_MAX_Y := 4.5  # m

var tofu := Tofu.new()
var ride := CarouselRide.new()
var neighbors := Neighbors.new()
var surprises := Surprises.new()
var _leaves: FallingLeaves
var _t := 0.0
var _bounds := Rect2(0.0, 0.0, 60.0, 50.0)
var _ground_y := 0.0
var _street_y := 0.0  # m, the highest one: the swifts are over it
var _swifts: MultiMesh
var _motes: MultiMesh
var _swift_centers: PackedVector2Array = []
var _swift_radii: PackedFloat32Array = []
var _swift_heights: PackedFloat32Array = []
var _swift_speeds: PackedFloat32Array = []
var _swift_phases: PackedFloat32Array = []
var _mote_origins: PackedVector3Array = []
var _mote_phases: PackedFloat32Array = []


func bind(layout: Layout, city: Node3D = null) -> void:
	_bounds = layout.world_bounds
	_ground_y = layout.ground_y
	_street_y = _ground_y
	for s in layout.solids:  # high over the highest street of a hill town too
		if s.kind.id == "ground":
			_street_y = maxf(_street_y, s.top())
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261213
	_setup_swifts(rng)
	_setup_motes(rng)
	if tofu.get_parent() == null:
		add_child(tofu)
		add_child(ride)
		add_child(neighbors)
		add_child(surprises)
	tofu.bind(layout)
	ride.bind(layout)
	if _leaves != null:
		_leaves.free()
	_leaves = FallingLeaves.open(layout, GreyboxBuilder.load_style(layout))
	if _leaves != null:
		add_child(_leaves)
	if city != null:
		neighbors.bind(layout, city)
		surprises.bind(layout)
	update(0.0)


func update(dt: float, world: SimWorld = null, raining := false) -> void:
	_t += dt
	var dogs := PackedVector3Array()
	if world != null:
		for d in world.dogs:
			dogs.append(d.position)
	tofu.update(dt, dogs)
	ride.update(dt)
	neighbors.update(dt, dogs, raining)
	if world != null:
		surprises.update(dt, world.dogs, neighbors.balconies, raining)
	if _leaves != null and not dogs.is_empty():
		_leaves.update(dt, dogs[0])
	if _swifts != null:
		for i in SWIFT_COUNT:
			_swifts.set_instance_transform(i, swift_pose(i))
	if _motes != null:
		for i in MOTE_COUNT:
			var o := _mote_origins[i]
			var ph := _mote_phases[i]
			var pos := Vector3(
				o.x + sin(_t * 0.45 + ph) * 1.4,
				o.y + sin(_t * 0.7 + ph * 1.7) * 0.45,
				o.z + cos(_t * 0.38 + ph * 1.3) * 1.4
			)
			_motes.set_instance_transform(i, Transform3D(Basis.IDENTITY, pos))


## World position of swift `i` at the current time (pure, testable headless).
func swift_position(i: int) -> Vector3:
	var ang := _swift_phases[i] + _t * _swift_speeds[i]
	var r := _swift_radii[i]
	var cx := _swift_centers[i].x
	var cz := _swift_centers[i].y
	return Vector3(
		cx + cos(ang) * r, _street_y + _swift_heights[i] + sin(ang * 2.0) * 0.8, cz + sin(ang) * r
	)


func _setup_swifts(rng: RandomNumberGenerator) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = SWIFT_COUNT
	mm.mesh = swift()
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#1e2330")
	mat.roughness = 0.85
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mmi)
	_swifts = mm
	for _i in SWIFT_COUNT:
		var cx := rng.randf_range(_bounds.position.x + 12.0, _bounds.end.x - 12.0)
		var cz := rng.randf_range(_bounds.position.y + 12.0, _bounds.end.y - 12.0)
		_swift_centers.append(Vector2(cx, cz))
		_swift_radii.append(rng.randf_range(7.0, 16.0))
		_swift_heights.append(rng.randf_range(SWIFT_MIN_Y, SWIFT_MAX_Y))
		_swift_speeds.append(rng.randf_range(0.45, 0.85) * (1.0 if rng.randf() < 0.5 else -1.0))
		_swift_phases.append(rng.randf_range(0.0, TAU))


func swift_pose(i: int) -> Transform3D:
	var ang := _swift_phases[i] + _t * _swift_speeds[i]
	var way := signf(_swift_speeds[i])
	var b := Basis.looking_at(Vector3(-sin(ang), 0.0, cos(ang)) * way, Vector3.UP)
	# leaning into the turn
	return Transform3D(b * Basis(Vector3.FORWARD, 0.28 * way), swift_position(i))


## A sickle with a body and a forked tail, flying to -z.
static func swift() -> ArrayMesh:
	var k := KitMesh.new()
	k.ball(Color.WHITE, Vector3(0.045, 0.04, 0.17), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var wrist := Vector3(side * 0.2, 0.03, -0.1)
		var elbow := Vector3(side * 0.17, 0.02, 0.03)
		k.sheet(Color.WHITE, Vector3(0.0, 0.02, -0.07), Vector3(0.0, 0.02, 0.07), wrist)
		k.sheet(Color.WHITE, Vector3(0.0, 0.02, 0.07), elbow, wrist)
		k.sheet(Color.WHITE, wrist, elbow, Vector3(side * 0.52, 0.0, 0.17))
		k.sheet(
			Color.WHITE,
			Vector3(0.0, 0.0, 0.1),
			Vector3(side * 0.02, 0.0, 0.2),
			Vector3(side * 0.08, 0.0, 0.33)
		)
	return k.sewn()


func _setup_motes(rng: RandomNumberGenerator) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = MOTE_COUNT
	var dot := SphereMesh.new()
	dot.radius = 0.032
	dot.height = 0.064
	dot.radial_segments = 6
	dot.rings = 3
	mm.mesh = dot
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#fff2cc")
	mat.emission_enabled = true
	mat.emission = Color("#ffe5a3")
	mat.emission_energy_multiplier = 1.3
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 60.0
	add_child(mmi)
	_motes = mm
	for _i in MOTE_COUNT:
		var px := rng.randf_range(_bounds.position.x + 6.0, _bounds.end.x - 6.0)
		var pz := rng.randf_range(_bounds.position.y + 6.0, _bounds.end.y - 6.0)
		var py := _ground_y + rng.randf_range(MOTE_MIN_Y, MOTE_MAX_Y)
		_mote_origins.append(Vector3(px, py, pz))
		_mote_phases.append(rng.randf_range(0.0, TAU))
