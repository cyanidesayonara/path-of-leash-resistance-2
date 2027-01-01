class_name SkaterView
extends Node3D
## The skater of Plaça dels Àngels (docs/specs/raval.md), drawn from SkaterSim:
## someone with the human's own body, side on to where they are going, on a
## board that rolls, pops up under them and gets away; the line they ride,
## chalked along the stone and lit while they are coming; what they say to a
## leash. Reads the sim, never writes it.

const LOOK := {
	"hair": 3,
	"hair_color": 1,
	"face": 0,
	"skin": 2,
	"glasses": 0,
	"hoodie": 4,
	"trousers": 2,
	"shoes": 1,
	"cans": 2
}
const DECK := Vector3(0.21, 0.018, 0.8)  # m
const DECK_AT := 0.1  # m off the ground
const WHEEL := 0.03  # m
const LINE_WIDE := 0.09  # m
const DASH := 1.1  # m
const CHALK := Color("#f2ead6")
const HOT := Color("#ffb020")
const INK := Color("#26282c")
const GRIP := Color("#2d2f33")
const MAPLE := Color("#c98a4e")
const RUBBER := Color("#f0e6cf")
const YES := "OLLIE!"
const SHOWY := "KICKFLIP!"
const EVERY := 3  # leaps: each third one is a kickflip
const NOSE_UP := 0.62  # rad, as the tail hits the stone
const NOSE_DOWN := 0.14  # rad, coming down to land flat
const LEAN := 0.45  # of the board's tilt, taken by whoever is on it
const NO := "Hey! The leash!"
const HEARD := 38.0  # m
const SAY_FOR := 1.6  # s
const SIDE_ON := 1.25  # rad from the way they go

var body: HumanBody
var board: Node3D
var said: Label3D
var _world: SimWorld
var _line: StandardMaterial3D
var _wheels: AudioStreamPlayer3D
var _knock: AudioStreamPlayer3D
var _was := SkaterSim.Phase.WAIT
var _from := Vector3.ZERO
var _said := 0.0
var _jumped := 0
var _loose := 0.0
var _at := 0.0
var _turn := 0.0


func bind(world: SimWorld) -> void:
	_world = world
	for c in get_children():
		remove_child(c)
		c.queue_free()
	visible = world.skater != null
	if world.skater == null:
		return
	body = HumanBody.new()
	add_child(body)
	body.build(LOOK, 1)
	if body.phone != null:
		body.phone.visible = false
	board = Node3D.new()
	board.name = "Board"
	var deck := MeshInstance3D.new()
	deck.mesh = board_mesh()
	board.add_child(deck)
	add_child(board)
	said = Label3D.new()
	said.font_size = 46
	said.pixel_size = 0.008
	said.outline_size = 12
	said.outline_modulate = INK
	said.modulate = HOT
	said.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(said)
	_wheels = _sound(SkateSynth.roll(), -8.0)
	_knock = _sound(SkateSynth.pop(), 0.0)
	_add_line(world.skater)
	_from = world.skater.position()
	_jumped = world.skater.jumped
	draw(1.0)


func before_step() -> void:
	if _world != null and _world.skater != null:
		_from = _world.skater.position()


func draw(alpha: float) -> void:
	if _world == null or _world.skater == null:
		return
	var sim := _world.skater
	var t := (_world.tick + alpha) * SimClock.DT
	var dt := clampf(t - _at, 0.0, 0.1)
	_at = t
	var at := _from.lerp(sim.position(), alpha)
	var up := sim.height()
	var down := sim.phase == SkaterSim.Phase.DOWN
	var riding := sim.phase == SkaterSim.Phase.RIDE or sim.phase == SkaterSim.Phase.OLLIE
	var way := sim.facing()
	body.position = at + Vector3.UP * (up + (0.0 if down else DECK_AT + DECK.y))
	var side := atan2(way.x, way.z) + (SIDE_ON if not down else 0.0)
	_turn = lerp_angle(_turn, side, 1.0 - exp(-9.0 * dt))
	var leant := Basis(Vector3.UP.cross(way).normalized(), _tilt(sim) * LEAN)
	body.basis = leant * Basis(Vector3.UP, _turn)
	body.mood = HumanBody.Mood.STOP
	if down:
		body.mood = HumanBody.Mood.FALLEN
	elif riding:
		body.mood = HumanBody.Mood.SLIDE
	body.speed = 0.0
	body.eyes_up = true
	body.tick(dt, 0.0)
	_place_board(sim, at, way, dt)
	_talk(sim, at, dt)
	_line.albedo_color = Color(HOT if sim.coming() else CHALK, 0.75 if sim.coming() else 0.35)
	_sounds(sim, at)
	_was = sim.phase


## How far the board's nose points down (rad; up is negative): the tail tapped
## as they call for room, then an ollie's own arc, nose up off the stone, level
## at the top and flat again to land.
static func _tilt(sim: SkaterSim) -> float:
	if sim.phase == SkaterSim.Phase.OLLIE:
		var k := sim.timer / SkaterSim.HANG
		var pop := smoothstep(0.0, 0.16, k) * (1.0 - smoothstep(0.2, 0.52, k))
		var drop := smoothstep(0.52, 0.72, k) * (1.0 - smoothstep(0.78, 1.0, k))
		return NOSE_DOWN * drop - NOSE_UP * pop
	if sim.calling():
		return -0.22 * absf(sin(sim.timer * 14.0))
	return 0.0


static func showy(leap: int) -> bool:
	return leap > 0 and leap % EVERY == 0


## Under their feet all the way over, or once round its own length on a
## kickflip, and off on its own when they fall.
func _place_board(sim: SkaterSim, at: Vector3, way: Vector3, dt: float) -> void:
	_loose = _loose + dt if sim.phase == SkaterSim.Phase.DOWN else 0.0
	var ahead := Basis.looking_at(-way, Vector3.UP)
	var flip := 0.0
	if sim.phase == SkaterSim.Phase.OLLIE and showy(sim.jumped):
		flip = smoothstep(0.12, 0.72, sim.timer / SkaterSim.HANG) * TAU
	var spin := Basis(Vector3.RIGHT, _tilt(sim)) * Basis(Vector3.BACK, flip)
	board.basis = ahead * spin
	board.position = at + Vector3.UP * (DECK_AT + sim.height())
	if _loose > 0.0:
		var off := 2.2 * (1.0 - exp(-_loose * 2.4))
		board.position += way * off
		board.basis = ahead * Basis(Vector3.UP, minf(_loose, 0.7) * 2.0)


func _talk(sim: SkaterSim, at: Vector3, dt: float) -> void:
	_said = maxf(_said - dt, 0.0)
	if sim.jumped > _jumped:
		_jumped = sim.jumped
		said.text = SHOWY if showy(sim.jumped) else YES
		_said = SAY_FOR
	elif sim.phase == SkaterSim.Phase.DOWN and _was != SkaterSim.Phase.DOWN:
		said.text = NO
		_said = SAY_FOR
	said.visible = _said > 0.0
	said.position = at + Vector3.UP * (2.2 + sim.height())


func _sounds(sim: SkaterSim, at: Vector3) -> void:
	_wheels.position = at
	_knock.position = at
	if not is_inside_tree():
		return
	var rolls := sim.phase == SkaterSim.Phase.RIDE
	if rolls != _wheels.playing:
		_wheels.playing = rolls
	_wheels.pitch_scale = 0.6 + 0.4 * sim.speed / SkaterSim.SPEED
	if sim.phase == _was:
		return
	if sim.phase == SkaterSim.Phase.OLLIE:
		_knock.stream = SkateSynth.pop()
		_knock.play()
	elif sim.phase == SkaterSim.Phase.DOWN:
		_knock.stream = SkateSynth.clatter()
		_knock.play()


static func board_mesh() -> ArrayMesh:
	var t := ToyMesh.new()
	var cache: Dictionary[String, Material] = {}
	var maple := ToyMesh.paint(cache, "maple", MAPLE, 0.6)
	var grip := ToyMesh.paint(cache, "grip", GRIP, 0.95)
	var steel := ToyMesh.paint(cache, "steel", Color("#9aa1a5"), 0.4, 0.6)
	var rubber := ToyMesh.paint(cache, "rubber", RUBBER, 0.7)
	var flat := DECK.z * 0.66
	t.box(maple, Vector3(DECK.x, DECK.y, flat), Vector3.ZERO)
	t.box(grip, Vector3(DECK.x, 0.004, flat), Vector3.UP * (DECK.y * 0.5 + 0.002))
	for end: float in [-1.0, 1.0]:
		var lift := Basis(Vector3.RIGHT, -end * 0.35)
		var tip := Vector3(0.0, 0.024, end * (flat * 0.5 + 0.06))
		t.box(maple, Vector3(DECK.x * 0.92, DECK.y, 0.15), tip, lift)
		var truck := Vector3(0.0, -0.035, end * flat * 0.36)
		t.box(steel, Vector3(0.15, 0.03, 0.05), truck)
		for side: float in [-1.0, 1.0]:
			var hub := truck + Vector3(side * 0.09, -0.03, 0.0)
			t.cylinder(rubber, WHEEL, WHEEL, 0.035, hub, 10, Basis(Vector3.BACK, PI * 0.5))
	return t.mesh()


## Dashes along the whole line, just over the stone.
func _add_line(sim: SkaterSim) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var off := sim.to - sim.from
	var way := off.normalized()
	var side := way.cross(Vector3.UP) * LINE_WIDE * 0.5
	var n := floori(off.length() / (DASH * 2.0))
	for k in n:
		var a := sim.from + way * (k * DASH * 2.0) + Vector3.UP * 0.012
		var b := a + way * DASH
		for p: Vector3 in [a - side, b - side, b + side, a - side, b + side, a + side]:
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	var mi := MeshInstance3D.new()
	mi.name = "Line"
	mi.mesh = st.commit()
	_line = StandardMaterial3D.new()
	_line.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_line.cull_mode = BaseMaterial3D.CULL_DISABLED
	_line.roughness = 0.95
	mi.material_override = _line
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _sound(stream: AudioStream, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.max_distance = HEARD
	p.unit_size = 5.0
	p.bus = AudioBuses.EFFECTS
	add_child(p)
	return p
