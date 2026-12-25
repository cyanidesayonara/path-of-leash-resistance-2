class_name DominoView
extends Node3D
## What moves at Santa Coloma's domino tables (docs/specs/santa-coloma.md),
## drawn from DominoSim: the elder's arm going up with the winning tile, a
## chalk ring on the ground closing in while he holds it there, "Capicua!",
## and the slam that makes every tile jump. Reads the sim, never writes it.

const ARM := 0.055  # m
const UP := Vector3(0.24, 1.78, 0.66)  # m, his hand at its highest, table's frame
const DOWN := Vector3(0.12, 0.82, 0.3)
const SHOULDER := Vector3(0.2, HillFurniture.SHOULDER, 0.78)
const TILE := Vector3(0.2, 0.36, 0.05)
const TILES := 14
const JUMP := 0.55  # s the tiles are in the air
const FALL := 0.09  # s his hand takes to come down
const RING_WIDE := 0.09  # m
const CALL := "CAPICUA!"
const CALL_HEIGHT := 2.35  # m
const CALL_STAYS := 0.9  # s after the slam
const IVORY := Color("#f4eddc")
const INK := Color("#26282c")
const CHALK := Color("#ffd166")
const HOT := Color("#e5487a")
const HEARD := 45.0  # m

var tables: Array[Node3D] = []
var arms: Array[MeshInstance3D] = []
var _world: SimWorld
var _hands: Array[Node3D] = []
var _rings: Array[MeshInstance3D] = []
var _calls: Array[Label3D] = []
var _jumps: Array[MultiMesh] = []
var _taps: Array[AudioStreamPlayer3D] = []
var _slams: Array[AudioStreamPlayer3D] = []
var _was := PackedInt32Array()


func bind(world: SimWorld) -> void:
	_world = world
	for t in tables:
		remove_child(t)
		t.queue_free()
	for list: Array in [tables, arms, _hands, _rings, _calls, _jumps, _taps, _slams]:
		list.clear()
	if world.domino == null:
		return
	_was = world.domino.state.duplicate()
	var cache: Dictionary[String, Material] = {}
	for at in world.domino.tables:
		_add_table(at, cache)
	draw(0.0)


func draw(alpha: float) -> void:
	if _world == null or _world.domino == null:
		return
	var sim := _world.domino
	for i in tables.size():
		var s := sim.state[i]
		var t := sim.state_t[i] + alpha * SimClock.DT
		if s != _was[i] and is_inside_tree():
			if s == DominoSim.State.RAISED:
				_taps[i].play()
			elif s == DominoSim.State.SLAMMED:
				_taps[i].stop()
				_slams[i].play()
		_was[i] = s
		var held := s == DominoSim.State.RAISED
		var since := t if s == DominoSim.State.SLAMMED else -1.0
		var up := 0.0
		if held:
			up = smoothstep(0.0, 0.3, t)
		elif since >= 0.0:
			up = clampf(1.0 - since / FALL, 0.0, 1.0)
		_pose(i, up, sin(t * 34.0) * 0.02 if held else 0.0)
		var share := sim.raised(i)
		_rings[i].visible = held
		if held:
			# it closes on the table as the time runs out
			_rings[i].scale = Vector3.ONE * lerpf(1.0, 0.55, share)
			var m: StandardMaterial3D = _rings[i].material_override
			var beat := 0.5 + 0.5 * sin(t * TAU * lerpf(2.0, 5.0, share))
			m.albedo_color = CHALK.lerp(HOT, share)
			m.albedo_color.a = 0.55 + 0.4 * beat
		_calls[i].visible = held or (since >= 0.0 and since < CALL_STAYS)
		_calls[i].scale = Vector3.ONE * (1.0 + (0.35 * share if held else 0.35))
		_jump(i, since)


func _add_table(at: Vector3, cache: Dictionary[String, Material]) -> void:
	var root := Node3D.new()
	root.name = "Dominoes%d" % tables.size()
	root.position = at
	add_child(root)
	tables.append(root)
	# the player at -z, his far hand (HillFurniture._table leaves it to us)
	var seat := Node3D.new()
	seat.basis = Basis(Vector3.UP, PI)
	root.add_child(seat)
	var arm := MeshInstance3D.new()
	arm.name = "Arm"
	arm.material_override = ToyMesh.paint(cache, "shirt", HillFurniture.SHIRTS[2], 0.9)
	var limb := CylinderMesh.new()
	limb.top_radius = ARM
	limb.bottom_radius = ARM
	limb.height = 1.0
	limb.radial_segments = 8
	limb.rings = 1
	arm.mesh = limb
	seat.add_child(arm)
	arms.append(arm)
	var hand := Node3D.new()
	seat.add_child(hand)
	_hands.append(hand)
	var t := ToyMesh.new()
	t.ball(ToyMesh.paint(cache, "skin", HillFurniture.SKIN[2], 0.8), 0.065, Vector3.ZERO)
	_tile(t, Vector3.UP * 0.2, cache)
	var held := MeshInstance3D.new()
	held.mesh = t.mesh()
	hand.add_child(held)
	_rings.append(_ring(root))
	_calls.append(_call(root))
	_jumps.append(_loose(root, cache))
	_taps.append(_sound(root, HillSynth.taps(DominoSim.RAISE_TIME), -4.0))
	_slams.append(_sound(root, HillSynth.slam(), 3.0))


## The double six, big enough to read from down the street.
static func _tile(t: ToyMesh, at: Vector3, cache: Dictionary[String, Material]) -> void:
	var ivory := ToyMesh.paint(cache, "ivory", IVORY, 0.35)
	var ink := ToyMesh.paint(cache, "ink", INK, 0.6)
	t.box(ivory, TILE, at)
	for side: float in [-1.0, 1.0]:
		var face := at + Vector3.BACK * side * (TILE.z * 0.5 + 0.002)
		t.box(ink, Vector3(TILE.x * 0.84, 0.01, 0.006), face)
		for half: float in [-1.0, 1.0]:
			for k in 6:
				var x := (k % 2 - 0.5) * TILE.x * 0.5
				var y := half * TILE.y * 0.25 + (floorf(k / 2.0) - 1.0) * TILE.y * 0.13
				t.box(ink, Vector3(0.03, 0.03, 0.006), face + Vector3(x, y, 0.0))


## The arm from his shoulder to where his hand is, 0 on the table to 1 up.
func _pose(i: int, up: float, shake: float) -> void:
	var hand := DOWN.lerp(UP, up) + Vector3.RIGHT * shake
	_hands[i].position = hand
	_hands[i].rotation.x = lerpf(-PI * 0.5, 0.0, up)
	var way := hand - SHOULDER
	var side := way.cross(Vector3.RIGHT).normalized()
	arms[i].basis = Basis(side.cross(way).normalized(), way, side)
	arms[i].position = (hand + SHOULDER) * 0.5


func _ring(root: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Chalk"
	var torus := TorusMesh.new()
	torus.outer_radius = DominoSim.REACH
	torus.inner_radius = DominoSim.REACH - RING_WIDE * 2.0
	torus.rings = 48
	torus.ring_segments = 6
	mi.mesh = torus
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.position = Vector3.UP * 0.02
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


func _call(root: Node3D) -> Label3D:
	var l := Label3D.new()
	l.text = CALL
	l.font_size = 64
	l.pixel_size = 0.006
	l.outline_size = 16
	l.modulate = CHALK
	l.outline_modulate = INK
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = Vector3.UP * CALL_HEIGHT
	root.add_child(l)
	return l


## The tiles on the table that jump at the slam.
func _loose(root: Node3D, cache: Dictionary[String, Material]) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	box.size = Vector3(0.1, 0.022, 0.055)
	mm.mesh = box
	mm.instance_count = TILES
	var mi := MultiMeshInstance3D.new()
	mi.name = "Tiles"
	mi.multimesh = mm
	mi.material_override = ToyMesh.paint(cache, "ivory", IVORY, 0.35)
	mi.custom_aabb = AABB(Vector3.ZERO, Vector3.ZERO).grow(3.0)
	root.add_child(mi)
	return mm


func _jump(i: int, since: float) -> void:
	var f := clampf(since / JUMP, 0.0, 1.0) if since >= 0.0 else 0.0
	var high := 4.0 * f * (1.0 - f)
	for k in TILES:
		var a := TAU * k / TILES + k * 0.7
		var r := 0.22 + 0.2 * fposmod(k * 0.618, 1.0)
		var at := Vector3(sin(a) * r, HillFurniture.TABLE_TOP + 0.012, cos(a) * r)
		at.y += high * (0.25 + 0.3 * fposmod(k * 0.37, 1.0))
		var spin := Basis(Vector3(cos(a), 0.0, -sin(a)), TAU * f) * Basis(Vector3.UP, a)
		_jumps[i].set_instance_transform(k, Transform3D(spin, at))


func _sound(root: Node3D, stream: AudioStreamWAV, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.unit_size = 7.0
	p.max_distance = HEARD
	p.bus = AudioBuses.EFFECTS
	p.position = Vector3.UP
	root.add_child(p)
	return p
