class_name SnackView
extends Node3D
## The food in the street (SnackSim, docs/specs/street-life.md): what lies
## there, and the gulp and the crumbs when a dog has it. Reads the sim and
## never writes it.

const BREAD := Color("#d9a552")
const CRUST := Color("#b5732f")
const WRAP := Color("#e9e2d0")
const GREENS := Color("#6f9c46")
const MEAT := Color("#8a4b2c")
const TOMATO := Color("#cf4a2c")
const CHEESE := Color("#f0c04c")
const SIZE := 1.5  # times life, to read from the play camera
const GULP := 0.18  # s it takes to go down
const CRUMBS := 7
const CRUMB_TIME := 1.6  # s they lie there
const MUNCH_DB := -4.0
const RANGE := 60.0  # m from which it still shows

var _world: SimWorld
var _food: Array[MeshInstance3D] = []
## Per food: seconds since it was eaten, -1 while it lies there.
var _gone := PackedFloat32Array()
var _munch: AudioStreamPlayer3D
var _crumbs: Array[MeshInstance3D] = []
var _cache: Dictionary[String, Material] = {}


## The view of `world`'s food, under `parent`; none where nobody dropped any.
static func open(parent: Node, world: SimWorld) -> SnackView:
	if world.snacks == null:
		return null
	var v := SnackView.new()
	parent.add_child(v)
	v.bind(world)
	return v


func bind(world: SimWorld) -> void:
	_world = world
	var meshes: Dictionary[String, Mesh] = {}
	for k in world.snacks.spots.size():
		var food := world.snacks.foods[k]
		if not meshes.has(food):
			meshes[food] = mesh_of(food, _cache)
		var one := _show(meshes[food], world.snacks.spots[k])
		one.rotation.y = fmod(k * 2.4, TAU)
		one.scale = Vector3.ONE * SIZE
		_food.append(one)
		_gone.append(-1.0)
		_crumbs.append(null)
	_munch = AudioStreamPlayer3D.new()
	_munch.stream = SoundSynth.munch()
	_munch.volume_db = MUNCH_DB
	_munch.bus = AudioBuses.EFFECTS
	add_child(_munch)


func _process(delta: float) -> void:
	for k in _food.size():
		if _world.snacks.eaten[k] == 0 or _gone[k] > CRUMB_TIME:
			continue
		if _gone[k] < 0.0:
			_gone[k] = 0.0
			_munch.position = _food[k].position
			if is_inside_tree():
				_munch.play()
			_crumbs[k] = _show(_crumb_mesh(k), _food[k].position)
		_gone[k] += delta
		_food[k].scale = Vector3.ONE * SIZE * maxf(0.01, 1.0 - _gone[k] / GULP)
		_food[k].visible = _gone[k] < GULP
		_crumbs[k].transparency = clampf(_gone[k] / CRUMB_TIME * 2.0 - 1.0, 0.0, 1.0)
		_crumbs[k].visible = _gone[k] < CRUMB_TIME


func _show(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var one := MeshInstance3D.new()
	one.mesh = mesh
	one.position = at
	one.visibility_range_end = RANGE
	add_child(one)
	return one


func _crumb_mesh(seed_value: int) -> Mesh:
	var t := ToyMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for _i in CRUMBS:
		var out := (
			Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(0.05, 0.2)
		)
		t.ball(
			_paint(_cache, CRUST),
			rng.randf_range(0.008, 0.018),
			out + Vector3.UP * 0.01,
			Vector3.ONE,
			5
		)
	return t.mesh()


static func _paint(cache: Dictionary[String, Material], col: Color) -> Material:
	return ToyMesh.paint(cache, col.to_html(), col, 0.75)


## One of SnackSim.FOODS, its foot at the origin; a little over life size.
static func mesh_of(food: String, cache: Dictionary[String, Material]) -> Mesh:
	var t := ToyMesh.new()
	var bread: Material = _paint(cache, BREAD)
	var crust: Material = _paint(cache, CRUST)
	var paper: Material = _paint(cache, WRAP)
	var lying := Basis(Vector3.RIGHT, PI * 0.5)
	match food:
		"kebab":  # half a rolled one, still in its paper
			t.cylinder(paper, 0.052, 0.062, 0.17, Vector3(0, 0.06, -0.06), 9, lying)
			t.cylinder(bread, 0.054, 0.054, 0.12, Vector3(0, 0.06, 0.07), 9, lying)
			_bits(
				t,
				[_paint(cache, MEAT), _paint(cache, GREENS), _paint(cache, TOMATO)],
				Vector3(0, 0.06, 0.14)
			)
		"croissant":
			for k in 5:
				var a := (k - 2) * 0.55
				var at := Vector3(sin(a) * 0.11, 0.056, cos(a) * 0.11 - 0.07)
				var fat := 0.068 - absf(k - 2) * 0.013
				t.ball(bread if k % 2 == 0 else crust, fat, at, Vector3(1.0, 0.85, 1.0), 8)
		"pizza":
			_slice(t, bread, 0.0, 0.025, 1.0)
			_slice(t, _paint(cache, CHEESE), 0.025, 0.034, 0.9)
			t.cylinder(
				crust,
				0.024,
				0.024,
				0.24,
				Vector3(0, 0.024, -0.14),
				7,
				Basis(Vector3.BACK, PI * 0.5)
			)
			for at: Vector2 in [Vector2(-0.045, -0.08), Vector2(0.04, -0.06), Vector2(0.0, 0.03)]:
				t.cylinder(_paint(cache, TOMATO), 0.024, 0.022, 0.01, Vector3(at.x, 0.038, at.y), 8)
		"churros":
			for k in 4:
				var turn := Basis(Vector3.UP, (k - 1.5) * 0.35) * lying
				var at := Vector3((k - 1.5) * 0.045, 0.022 + 0.03 * (k % 2), 0)
				t.cylinder(crust if k % 2 == 0 else bread, 0.02, 0.02, 0.24, at, 6, turn)
		"sandwich":  # an end of an entrepà
			t.ball(bread, 0.075, Vector3(0, 0.028, 0), Vector3(0.8, 0.36, 1.5), 9)
			t.box(_paint(cache, TOMATO), Vector3(0.12, 0.014, 0.2), Vector3(0, 0.055, 0))
			t.box(_paint(cache, GREENS), Vector3(0.13, 0.01, 0.19), Vector3(0, 0.066, 0))
			t.ball(crust, 0.075, Vector3(0, 0.082, 0), Vector3(0.8, 0.42, 1.5), 9)
		_:  # croquettes
			t.box(paper, Vector3(0.24, 0.012, 0.2), Vector3(0, 0.006, 0))
			for at: Vector2 in [Vector2(-0.055, -0.03), Vector2(0.05, -0.04), Vector2(0.0, 0.05)]:
				t.ball(crust, 0.036, Vector3(at.x, 0.045, at.y), Vector3(1.0, 0.9, 1.5), 8)
	return t.mesh()


static func _bits(t: ToyMesh, mats: Array, at: Vector3) -> void:
	for k in 6:
		var a := TAU * k / 6.0
		var mat: Material = mats[k % mats.size()]
		t.ball(mat, 0.024, at + Vector3(cos(a), sin(a), 0) * 0.026, Vector3.ONE, 5)


## A wedge from the crust (-z) to its tip, between two heights.
static func _slice(t: ToyMesh, mat: Material, low: float, high: float, share: float) -> void:
	var a := Vector3(-0.12, 0, -0.14) * share
	var b := Vector3(0.12, 0, -0.14) * share
	var c := Vector3(0, 0, 0.16) * share
	var up := Vector3.UP * high
	var down := Vector3.UP * low
	t.leaf(mat, [a + up, b + up, c + up], Vector3.UP, [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN])
	for side: Array in [[a, c], [c, b], [b, a]]:
		var p: Vector3 = side[0]
		var q: Vector3 = side[1]
		var n := (q - p).cross(Vector3.UP).normalized()
		n = n if n.dot(p + q) > 0.0 else -n
		t.sheet(mat, [p + down, q + down, q + up, p + up], n)
