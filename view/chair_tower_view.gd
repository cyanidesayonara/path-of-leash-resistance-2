class_name ChairTowerView
extends Node3D
## The chair seller's tower (docs/specs/poblenou.md), drawn from ChairTower:
## chairs that sway and bend the way it leans, one more tossed up to the top,
## the strip it will fall on, the heap and the chairs going back up, what the
## seller says. The lowest chair is the solid's own (world/market_furniture.gd).
## Reads the sim, never writes it.

const CHAIRS := 8  # over the lowest
const BEND := 1.15  # m the top is off its foot before it goes
const TREMBLE := 0.035  # m
const TOSS := 0.75  # s, one more chair on its way up
const TOSS_FROM := Vector3(-2.6, 0.6, 0.6)
const EACH := 0.62  # of the time one chair takes to be put back
const HEARD := 34.0  # m
const SAY_FOR := 2.2  # s
const SAY_AT := Vector3(-3.0, 1.75, 0.6)
const CHALK := Color("#f2ead6")
const HOT := Color("#ffb020")
const INK := Color("#26282c")
const ONE_MORE: Array[String] = ["One more.", "It takes one more.", "And one for luck."]
const SAVED: Array[String] = ["Good dog. Ten percent off.", "See? Solid.", "That is how they sell."]
const DOWN: Array[String] = ["They were for sale.", "Sold as seen.", "Every one a bargain."]

var chairs: Array[Node3D] = []
var strip: MeshInstance3D
var said: Label3D
var _world: SimWorld
var _paint: StandardMaterial3D
var _creak: AudioStreamPlayer3D
var _crash: AudioStreamPlayer3D
var _said := 0.0
var _at := 0.0
var _was := ChairTower.Phase.STAND
var _saves := 0
var _heap: Array[Transform3D] = []


func bind(world: SimWorld) -> void:
	_world = world
	for c in get_children():
		remove_child(c)
		c.queue_free()
	chairs.clear()
	visible = world.chairs != null
	if world.chairs == null:
		return
	var cache: Dictionary[String, Material] = {}
	for k in CHAIRS:
		var t := ToyMesh.new()
		MarketFurniture.chair(t, cache, k + 1, Transform3D.IDENTITY)
		var mi := MeshInstance3D.new()
		mi.name = "Chair%d" % k
		mi.mesh = t.mesh()
		add_child(mi)
		chairs.append(mi)
	_add_strip()
	said = Label3D.new()
	said.font_size = 40
	said.pixel_size = 0.007
	said.outline_size = 11
	said.outline_modulate = INK
	said.modulate = CHALK
	said.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	said.visible = false
	said.position = world.chairs.at + SAY_AT
	add_child(said)
	_creak = _sound(ChairSynth.creak(), -4.0)
	_crash = _sound(ChairSynth.crash(), 2.0)
	_saves = world.chairs.saves
	_was = world.chairs.phase
	draw(1.0)


func draw(alpha: float) -> void:
	if _world == null or _world.chairs == null:
		return
	var sim := _world.chairs
	var t := (_world.tick + alpha) * SimClock.DT
	var dt := clampf(t - _at, 0.0, 0.1)
	_at = t
	if sim.phase == ChairTower.Phase.FALL and _was != ChairTower.Phase.FALL:
		_heap.clear()  # it lies the way this one goes
	for k in chairs.size():
		chairs[k].transform = _place(sim, k, t)
	_mark(sim)
	_talk(sim, dt)
	_sounds(sim)
	_was = sim.phase
	_saves = sim.saves


## Where the chair `k` over the lowest is.
func _place(sim: ChairTower, k: int, t: float) -> Transform3D:
	match sim.phase:
		ChairTower.Phase.FALL:
			var go := clampf(sim.timer / ChairTower.FALL_TIME, 0.0, 1.0)
			return _between(_standing(sim, k, 1.0, t), _lying(sim, k), go * go, 0.3)
		ChairTower.Phase.STACK:
			var each := ChairTower.STACK_TIME / chairs.size()
			var up := clampf((sim.timer - each * k) / (each * EACH), 0.0, 1.0)
			return _between(
				_lying(sim, k), _standing(sim, k, 0.0, t), smoothstep(0.0, 1.0, up), 1.0
			)
	var up_there := _standing(sim, k, sim.lean, t)
	if sim.phase == ChairTower.Phase.LEAN and k == chairs.size() - 1 and sim.timer < TOSS:
		var hand := Transform3D(Basis.IDENTITY, sim.at + TOSS_FROM)
		return _between(hand, up_there, sim.timer / TOSS, 1.6)
	return up_there


## On the pile, every other one turned, the whole of it bent the way it leans.
func _standing(sim: ChairTower, k: int, lean: float, t: float) -> Transform3D:
	var seat := MarketFurniture.SEAT
	var up := float(k + 1) / chairs.size()
	var out := BEND * lean * up * up
	var shake := sin(t * 11.0 + k * 0.9) * TREMBLE * lean * up
	var side := sim.way.cross(Vector3.UP)
	var at := sim.at + Vector3.UP * seat * (k + 1) + sim.way * out + side * shake
	var tip := Basis(Vector3.UP.cross(sim.way).normalized(), 0.55 * lean * up)
	return Transform3D(tip * Basis(Vector3.UP, 0.3 + k * 1.9), at)


## Where it ends up on the ground: the higher it was, the further out.
func _lying(sim: ChairTower, k: int) -> Transform3D:
	if _heap.is_empty():
		var side := sim.way.cross(Vector3.UP)
		for n in chairs.size():
			var out := 0.6 + (ChairTower.LONG - 0.9) * (n + 0.5) / chairs.size()
			var off := (float((n * 5) % 7) / 6.0 - 0.5) * 1.2
			var at := sim.at + sim.way * out + side * off + Vector3.UP * 0.21
			var roll := PI * 0.5 * (1.0 if n % 2 == 0 else -1.0)
			_heap.append(Transform3D(Basis(Vector3.UP, n * 2.3) * Basis(Vector3.BACK, roll), at))
	return _heap[k]


static func _between(a: Transform3D, b: Transform3D, k: float, hop: float) -> Transform3D:
	var out := a.interpolate_with(b, k)
	out.origin.y += hop * 4.0 * k * (1.0 - k)
	return out


## The strip it falls on, chalk from the first wobble and amber when late.
func _mark(sim: ChairTower) -> void:
	strip.visible = sim.warns()
	if not strip.visible:
		return
	var turned := Basis(Vector3.UP, atan2(sim.way.x, sim.way.z))
	strip.transform = Transform3D(turned, sim.at + Vector3.UP * 0.014)
	var late := sim.lean > ChairTower.WARN
	_paint.albedo_color = Color(HOT if late else CHALK, 0.3 + 0.5 * sim.lean)


func _talk(sim: ChairTower, dt: float) -> void:
	_said = maxf(_said - dt, 0.0)
	if sim.saves > _saves:
		_say(SAVED[sim.saves % SAVED.size()])
	elif sim.phase != _was and sim.phase == ChairTower.Phase.LEAN:
		_say(ONE_MORE[(sim.saves + sim.falls) % ONE_MORE.size()])
	elif sim.phase != _was and sim.phase == ChairTower.Phase.STACK:
		_say(DOWN[sim.falls % DOWN.size()])
	said.visible = _said > 0.0


func _say(line: String) -> void:
	said.text = line
	_said = SAY_FOR


func _sounds(sim: ChairTower) -> void:
	if not is_inside_tree():
		return
	var leans := sim.phase == ChairTower.Phase.LEAN
	if leans != _creak.playing:
		_creak.playing = leans
	_creak.pitch_scale = 0.8 + 0.6 * sim.lean
	if sim.phase == ChairTower.Phase.STACK and _was != ChairTower.Phase.STACK:
		_crash.play()


func _add_strip() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var w := ChairTower.WIDE
	var far := ChairTower.LONG
	var line := 0.09
	# hatched, so it does not look like a rug for sale
	_quad(st, Vector2(-w, 0.5), Vector2(-w + line, far))
	_quad(st, Vector2(w - line, 0.5), Vector2(w, far))
	_quad(st, Vector2(-w, far - line), Vector2(w, far))
	for k in 5:
		var z := 0.8 + k * (far - 1.2) / 5.0
		_quad(st, Vector2(-w * 0.62, z), Vector2(w * 0.62, z + 0.2))
	strip = MeshInstance3D.new()
	strip.name = "Strip"
	strip.mesh = st.commit()
	_paint = StandardMaterial3D.new()
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paint.roughness = 0.95
	strip.material_override = _paint
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strip)


static func _quad(st: SurfaceTool, a: Vector2, b: Vector2) -> void:
	for p: Vector2 in [a, Vector2(b.x, a.y), b, a, b, Vector2(a.x, b.y)]:
		st.add_vertex(Vector3(p.x, 0.0, p.y))


func _sound(stream: AudioStream, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.max_distance = HEARD
	p.unit_size = 5.0
	p.bus = AudioBuses.EFFECTS
	p.position = _world.chairs.at + Vector3.UP * 1.5
	add_child(p)
	return p
