class_name CoastLife
extends Node3D
## What moves in Badalona, and its bronze dog (docs/specs/badalona.md): the
## firecrackers, the train over its bridges where CoastTrain says it is, and
## Millie in bronze at the end of the pier with a bottle. Reads the sim, never
## writes anything.

const HIDE := 3.6  # m from the line's end, a car is inside the building there
const SIDE := 1.9  # m off the middle, the way it is going: two tracks
const CAR := Vector3(2.7, 2.75, 10.3)  # m
const FOOT := 0.62  # m, the floor over the rails
const CREAM := Color("#ece4d2")
const BAND := Color("#2f6f86")
const DOOR := Color("#c8543a")
const GLASS := Color("#26343d")
const ROOF := Color("#8f9294")
const IRON := Color("#2b2e31")
const LAMP := Color("#fff0c4")
const RUMBLE_DB := 2.0
const HEARD := 95.0  # m
const BRONZE := Color("#8a6a3a")
const BOTTLE := Color("#6f9f7c")
const DOG_BIG := 1.6

var cars: Array[Node3D] = []
var traca := TracaView.new()
var bronze: Node3D
var _world: SimWorld
var _rumble: AudioStreamPlayer3D


func bind(world: SimWorld) -> void:
	_world = world
	for c in get_children():
		remove_child(c)
		if c != traca:
			c.queue_free()
	cars.clear()
	bronze = null
	_rumble = null
	add_child(traca)
	traca.bind(world)
	for s in world.solids:
		if s.kind.id == "bronze_dog":
			bronze = _statue(s)
			add_child(bronze)
	if world.train == null:
		return
	var cache: Dictionary[String, Material] = {}
	var middle := _car(cache, false)
	var end := _car(cache, true)
	for k in CoastTrain.CARS:
		var mi := MeshInstance3D.new()
		mi.name = "Car%d" % k
		mi.mesh = end if k == 0 or k == CoastTrain.CARS - 1 else middle
		add_child(mi)
		cars.append(mi)
	_rumble = AudioStreamPlayer3D.new()
	_rumble.stream = CoastSynth.train_loop()
	_rumble.volume_db = RUMBLE_DB
	_rumble.unit_size = 9.0
	_rumble.max_distance = HEARD
	_rumble.bus = AudioBuses.EFFECTS
	add_child(_rumble)
	draw(0.0)


func draw(alpha: float) -> void:
	if _world == null:
		return
	traca.draw(alpha)
	var line := _world.train
	if line == null:
		return
	var tick := _world.tick + alpha
	var way := (line.to - line.from).normalized() * (-1.0 if line.back(tick) else 1.0)
	var right := way.cross(Vector3.UP)
	var seen := false
	for k in cars.size():
		var s := line.car(k, tick)
		cars[k].visible = line.here(tick) and s > HIDE and s < line.span - HIDE
		seen = seen or cars[k].visible
		cars[k].position = line.point(s) + right * SIDE
		# the last car's cab faces the other way
		var face := -way if k == cars.size() - 1 else way
		cars[k].basis = Basis.looking_at(face, Vector3.UP)
	_rumble.position = line.point(clampf(line.car(1, tick), 0.0, line.span))
	if seen != _rumble.playing and is_inside_tree():
		if seen:
			_rumble.play()
		else:
			_rumble.stop()


## A car, its wheels on the rails at y 0, facing -z: cream over a blue band,
## red doors, a cab's window at the front if it leads.
static func _car(cache: Dictionary[String, Material], cab: bool) -> ArrayMesh:
	var t := ToyMesh.new()
	var cream := ToyMesh.paint(cache, "cream", CREAM, 0.45)
	var band := ToyMesh.paint(cache, "band", BAND, 0.45)
	var door := ToyMesh.paint(cache, "door", DOOR, 0.45)
	var glass := ToyMesh.paint(cache, "glass", GLASS, 0.1, 0.4)
	var roof := ToyMesh.paint(cache, "roof", ROOF, 0.8)
	var iron := ToyMesh.paint(cache, "iron", IRON, 0.7, 0.2)
	var w := CAR.x
	var h := CAR.y
	var l := CAR.z
	t.box(iron, Vector3(w * 0.8, 0.3, l * 0.92), Vector3(0, FOOT - 0.12, 0))
	t.box(band, Vector3(w, h * 0.34, l), Vector3(0, FOOT + h * 0.17, 0))
	t.box(cream, Vector3(w, h * 0.1, l), Vector3(0, FOOT + h * 0.39, 0))
	t.box(glass, Vector3(w - 0.06, h * 0.3, l - 0.06), Vector3(0, FOOT + h * 0.59, 0))
	t.box(cream, Vector3(w, h * 0.26, l), Vector3(0, FOOT + h * 0.87, 0))
	t.box(roof, Vector3(w * 0.86, 0.16, l * 0.97), Vector3(0, FOOT + h + 0.08, 0))
	t.box(roof, Vector3(w * 0.5, 0.24, l * 0.4), Vector3(0, FOOT + h + 0.24, 0))
	for k in 9:
		var z := (k / 8.0 - 0.5) * (l - 0.3)
		for x: float in [-1.0, 1.0]:
			t.box(
				cream,
				Vector3(0.08, h * 0.3, 0.3),
				Vector3(x * (w - 0.06) * 0.5, FOOT + h * 0.59, z)
			)
	for z: float in [-0.27, 0.27]:
		for x: float in [-1.0, 1.0]:
			var at := Vector3(x * w * 0.5, FOOT + h * 0.4, z * l)
			t.box(door, Vector3(0.05, h * 0.74, 1.3), at)
			t.box(glass, Vector3(0.07, h * 0.26, 0.95), at + Vector3.UP * h * 0.17)
	if cab:
		var nose := -l * 0.5
		t.box(band, Vector3(w * 0.98, h * 0.4, 0.16), Vector3(0, FOOT + h * 0.2, nose - 0.06))
		t.box(glass, Vector3(w * 0.84, h * 0.32, 0.1), Vector3(0, FOOT + h * 0.62, nose - 0.03))
		var lamp := ToyMesh.paint(cache, "lamp", LAMP, 0.3)
		for x: float in [-0.34, 0.34]:
			var out := Basis(Vector3.RIGHT, PI * 0.5)
			t.cylinder(
				lamp, 0.13, 0.13, 0.08, Vector3(x * w, FOOT + h * 0.28, nose - 0.16), 12, out
			)
	var axle := Basis(Vector3.BACK, PI * 0.5)
	for z: float in [-0.36, -0.2, 0.2, 0.36]:
		for x: float in [-CoastFurniture.GAUGE, CoastFurniture.GAUGE]:
			t.cylinder(iron, 0.4, 0.4, 0.14, Vector3(x, 0.4, z * l), 14, axle)
	return t.mesh()


## Millie in bronze, in mid-trot on her plinth, and the bottle she came for.
static func _statue(s: Solid) -> Node3D:
	var root := Node3D.new()
	root.name = "BronzeDog"
	root.position = s.center + Vector3.UP * s.half.y
	var m := StandardMaterial3D.new()
	m.albedo_color = BRONZE
	m.metallic = 0.55
	m.roughness = 0.42
	var dog := MeshInstance3D.new()
	dog.mesh = CarouselRide.carved("mutt")
	dog.material_override = m
	dog.scale = Vector3.ONE * DOG_BIG
	dog.visibility_range_end = GreyboxBuilder.RANGE_LARGE
	root.add_child(dog)
	var t := ToyMesh.new()
	var cache: Dictionary[String, Material] = {}
	var glass := ToyMesh.paint(cache, "bottle", BOTTLE, 0.15, 0.1)
	var shape := PackedVector2Array(
		[
			Vector2(0.0, 0.0),
			Vector2(0.11, 0.0),
			Vector2(0.11, 0.34),
			Vector2(0.04, 0.46),
			Vector2(0.04, 0.6),
			Vector2(0.0, 0.6)
		]
	)
	t.lathe(glass, shape, Vector3(0.3, 0.0, -0.25), 12)
	var bottle := MeshInstance3D.new()
	bottle.name = "Bottle"
	bottle.mesh = t.mesh()
	root.add_child(bottle)
	return root
