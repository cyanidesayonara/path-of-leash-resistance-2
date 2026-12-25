class_name FunicularView
extends Node3D
## The funicular (docs/specs/tibidabo.md): its track up out of the woods and
## the old red and cream carriage on it, where Funicular says it is. The
## carriage tips with the ground, and the signals flash while it is near.
## Reads the sim's tick, never writes anything.

const GAUGE := 1.1  # m between the rails
const SLEEPER := Vector3(2.0, 0.1, 0.26)
const SLEEPER_STEP := 0.85  # m
const RAIL_STEP := 4.0  # m
const RAIL_TOP := 0.2  # m over the ground
const BODY := Vector3(2.3, 2.25, 7.4)  # m
const AXLES := 2.6  # m fore and aft of its middle
const RED := Color("#b32f2a")
const CREAM := Color("#efe3c8")
const GLASS := Color("#28404d")
const ROOF := Color("#6c6a66")
const IRON := Color("#2b2e31")
const TIMBER := Color("#5a4432")
const RAIL := Color("#8b9094")
const NEAR := 26.0  # m, a signal flashes when the carriage is this near
const FLASH := 2.6  # Hz
const LAMP_ON := Color("#ff5a3c")
const LAMP_OFF := Color("#5b1712")

var car: Node3D
var _world: SimWorld
var _lamps: Array[MeshInstance3D] = []
var _lamp_mat: StandardMaterial3D


func bind(world: SimWorld) -> void:
	_world = world
	if world.funicular == null:
		return
	_track(world.funicular)
	car = _carriage()
	add_child(car)
	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.emission_enabled = true
	for s in world.solids:
		if s.kind.id == "rail_signal":
			for z: float in [-0.085, 0.085]:
				var at := s.center + Vector3(0.0, s.half.y - 0.16, z)
				_lamps.append(Carved.ball(self, Vector3(0.085, 0.085, 0.03), at, _lamp_mat))
	draw(0.0)


func draw(alpha: float) -> void:
	if car == null:
		return
	var f := _world.funicular
	var at := f.along(_world.tick + alpha)
	var tail := f.point(maxf(at - AXLES, 0.0))
	var nose := f.point(at + AXLES)
	var lift := Vector3.UP * RAIL_TOP
	car.position = (tail + nose) * 0.5 + lift
	# at the top both axles are at the end of the line: keep it facing up it
	if nose.distance_to(tail) > 0.5:
		car.basis = Basis.looking_at((nose - tail).normalized(), Vector3.UP)
	var lit := false
	for l in _lamps:
		lit = lit or l.position.distance_to(car.position) < NEAR
	lit = lit and f.moving(_world.tick)
	lit = lit and fposmod(_world.tick * SimClock.DT * FLASH, 1.0) < 0.5
	_lamp_mat.albedo_color = LAMP_ON if lit else LAMP_OFF
	_lamp_mat.emission = LAMP_ON
	_lamp_mat.emission_energy_multiplier = 2.2 if lit else 0.0


func _track(f: Funicular) -> void:
	var t := ToyMesh.new()
	var cache: Dictionary[String, Material] = {}
	var steel := ToyMesh.paint(cache, "rail", RAIL, 0.35, 0.6)
	var iron := ToyMesh.paint(cache, "iron", IRON, 0.6, 0.3)
	var steps := ceili(f.length / RAIL_STEP)
	for side: float in [-0.5, 0.5, 0.0]:
		var line := PackedVector3Array()
		for k in steps + 1:
			var p := f.point(f.length * k / steps)
			line.append(p + Vector3(side * GAUGE, RAIL_TOP - 0.05 if side != 0.0 else 0.13, 0.0))
		t.tube(steel if side != 0.0 else iron, line, 0.05 if side != 0.0 else 0.022, 4)
	# the buffers at the top
	var top := f.point(f.length)
	for side: float in [-0.5, 0.5]:
		var red := ToyMesh.paint(cache, "red", RED, 0.55)
		var post := top + Vector3(side * GAUGE, 0.45, -AXLES - 1.6)
		t.box(red, Vector3(0.3, 0.9, 0.5), post)
	var rails := MeshInstance3D.new()
	rails.name = "Track"
	rails.mesh = t.mesh()
	rails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rails)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var s := ToyMesh.new()
	s.box(ToyMesh.paint(cache, "timber", TIMBER, 0.9), SLEEPER, Vector3.ZERO)
	mm.mesh = s.mesh()
	mm.instance_count = floori(f.length / SLEEPER_STEP)
	for k in mm.instance_count:
		var on := k * SLEEPER_STEP
		var way := f.point(on + 0.4) - f.point(maxf(on - 0.4, 0.0))
		var lie := Basis.looking_at(way.normalized(), Vector3.UP)
		mm.set_instance_transform(k, Transform3D(lie, f.point(on) + Vector3.UP * 0.05))
	var sleepers := MultiMeshInstance3D.new()
	sleepers.name = "Sleepers"
	sleepers.multimesh = mm
	sleepers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sleepers)


## The carriage, its wheels on the rails at y 0, facing up the line (-z): red
## below, cream above, five windows a side, a clerestory and a lamp.
static func _carriage() -> Node3D:
	var root := Node3D.new()
	root.name = "Carriage"
	var t := ToyMesh.new()
	var cache: Dictionary[String, Material] = {}
	var red := ToyMesh.paint(cache, "red", RED, 0.4)
	var cream := ToyMesh.paint(cache, "cream", CREAM, 0.5)
	var glass := ToyMesh.paint(cache, "glass", GLASS, 0.08, 0.4)
	var roof := ToyMesh.paint(cache, "roof", ROOF, 0.8)
	var iron := ToyMesh.paint(cache, "iron", IRON, 0.6, 0.3)
	var brass := ToyMesh.paint(cache, "brass", FairFurniture.BRASS, 0.35, 0.6)
	var w := BODY.x
	var h := BODY.y
	var l := BODY.z
	var foot := 0.42
	t.box(iron, Vector3(w * 0.8, 0.2, l * 0.94), Vector3(0, foot - 0.08, 0))
	t.box(red, Vector3(w, h * 0.42, l), Vector3(0, foot + h * 0.21, 0))
	t.box(brass, Vector3(w + 0.03, 0.05, l + 0.03), Vector3(0, foot + h * 0.42, 0))
	t.box(glass, Vector3(w - 0.12, h * 0.4, l - 0.12), Vector3(0, foot + h * 0.63, 0))
	t.box(cream, Vector3(w, h * 0.17, l), Vector3(0, foot + h * 0.915, 0))
	var bays := 5
	var y := foot + h * 0.63
	for k in bays + 1:
		var z := (float(k) / bays - 0.5) * (l - 0.16)
		for side: float in [-1.0, 1.0]:
			t.box(cream, Vector3(0.12, h * 0.42, 0.16), Vector3(side * (w - 0.12) * 0.5, y, z))
	for z: float in [-1.0, 1.0]:
		for x: float in [-0.36, 0.0, 0.36]:
			t.box(cream, Vector3(0.1, h * 0.42, 0.1), Vector3(x * w * 0.62, y, z * (l - 0.1) * 0.5))
		var out := Basis(Vector3.RIGHT, PI * 0.5)
		var lamp := Vector3(0, foot + h * 0.24, z * (l * 0.5 + 0.03))
		t.cylinder(brass, 0.15, 0.15, 0.1, lamp, 14, out)
		t.box(iron, Vector3(w * 0.9, 0.12, 0.14), Vector3(0, foot + 0.02, z * (l * 0.5 + 0.06)))
	t.box(roof, Vector3(w + 0.24, 0.1, l + 0.3), Vector3(0, foot + h + 0.05, 0))
	t.box(cream, Vector3(w * 0.52, 0.2, l * 0.86), Vector3(0, foot + h + 0.18, 0))
	t.box(roof, Vector3(w * 0.62, 0.08, l * 0.9), Vector3(0, foot + h + 0.31, 0))
	var axle := Basis(Vector3.BACK, PI * 0.5)
	for z: float in [-AXLES, -AXLES + 0.8, AXLES - 0.8, AXLES]:
		for side: float in [-0.5, 0.5]:
			t.cylinder(iron, 0.26, 0.26, 0.12, Vector3(side * GAUGE, 0.26, z), 14, axle)
	var body := MeshInstance3D.new()
	body.mesh = t.mesh()
	root.add_child(body)
	return root
