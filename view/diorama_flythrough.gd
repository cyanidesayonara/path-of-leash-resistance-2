class_name DioramaFlythrough
extends RefCounted
## Smooth golden-hour diorama flythrough camera for the Title Screen backdrop
## and --flythrough=1 trailer capture (M4 #42). Pure view/ math.

const LOOP_SECONDS := 36.0
const TITLE_SPEED := 0.45
## A piece of ground this wide is a square, not a street.
const SQUARE := 40.0  # m

var active := false
var time := 0.0
var _center := Vector3.ZERO
var _radius := 32.0
var _ground_y := 0.0
var _height := 22.0


func configure(bounds: Rect2, ground_y: float) -> void:
	_ground_y = ground_y
	var c := bounds.get_center()
	_center = Vector3(c.x, ground_y + 1.5, c.y)
	var span := minf(bounds.size.x, bounds.size.y)
	_radius = clampf(span * 0.28, 16.0, 56.0)
	_height = clampf(span * 0.16, 12.0, 32.0)


## Circles the square the dog waits in, between its middle and her, below the
## roofs: from over the whole barri they are all there is to see. With no
## square under her, the whole layout.
func over(layout: Layout, dog: Vector3) -> void:
	var flat := Vector2(dog.x, dog.z)
	var square := layout.world_bounds
	for s in layout.solids:
		if s.kind.id != "ground" or minf(s.half.x, s.half.z) * 2.0 < SQUARE:
			continue
		var half := Vector2(s.half.x, s.half.z)
		var ground := Rect2(Vector2(s.center.x, s.center.z) - half, half * 2.0)
		if ground.has_point(flat) and ground.get_area() < square.get_area():
			square = ground
	configure(square, layout.ground_y)
	if square != layout.world_bounds:
		_center.x = (_center.x + dog.x) * 0.5
		_center.z = (_center.z + dog.z) * 0.5


func start(p_time := 0.0) -> void:
	active = true
	time = p_time


func stop() -> void:
	active = false


func step(dt: float, rate := 1.0) -> void:
	if not active:
		return
	time = fmod(time + maxf(dt, 0.0) * rate, LOOP_SECONDS)


func camera_position() -> Vector3:
	var a := (time / LOOP_SECONDS) * TAU
	var r := _radius * (1.0 + 0.16 * sin(a * 2.0))
	var y := _ground_y + _height + 4.5 * sin(a * 3.0)
	return Vector3(_center.x + sin(a) * r, y, _center.z + cos(a) * r)


func look_target() -> Vector3:
	var a := (time / LOOP_SECONDS) * TAU
	return Vector3(
		_center.x + sin(a + 0.4) * (_radius * 0.22),
		_ground_y + 1.8,
		_center.z + cos(a + 0.4) * (_radius * 0.22)
	)


func apply(cam: Camera3D) -> void:
	if not active or cam == null:
		return
	var pos := camera_position()
	var tgt := look_target()
	if cam.is_inside_tree():
		cam.look_at_from_position(pos, tgt, Vector3.UP)
	else:
		cam.transform = Transform3D(Basis.looking_at(tgt - pos, Vector3.UP), pos)
