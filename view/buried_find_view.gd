class_name BuriedFindView
extends Node3D
## Loose earth a dog has dug, and what comes up out of it (BuriedFind,
## docs/specs/buried-find.md): a hole where she dug, and over the right one
## the thing itself, up in the air, turning, until it has been looked at.
## Reads the sim and never writes it.

const HIGH := 0.75  # m off the ground, held up
const RISE := 0.5  # s
const SHOWN := 5.0  # s in the air
const SHRINK := 0.4  # s
const SIZE := 1.5  # times life, to read from the play camera
const SPIN := 1.6  # rad/s
const GLOW := Color("#ffe2a0")

var _world: SimWorld
var _holes: DugHoles
## Per patch: whether its hole is drawn.
var _dug := PackedByteArray()
var _thing: Node3D
var _t := 0.0


static func open(parent: Node, world: SimWorld) -> BuriedFindView:
	if world == null or world.buried == null:
		return null
	var v := BuriedFindView.new()
	parent.add_child(v)
	v.bind(world)
	return v


func bind(world: SimWorld) -> void:
	_world = world
	_dug.resize(world.buried.patches.size())
	_holes = DugHoles.new()
	add_child(_holes)
	_thing = Node3D.new()
	_thing.position = world.buried.at
	_thing.visible = false
	add_child(_thing)
	var mi := MeshInstance3D.new()
	mi.mesh = LostThings.item_mesh(world.buried.item, {} as Dictionary[String, Material])
	mi.scale = Vector3.ONE * SIZE
	_thing.add_child(mi)
	var lit := OmniLight3D.new()
	lit.light_color = GLOW
	lit.light_energy = 0.8
	lit.omni_range = 2.2
	lit.position = Vector3(0.0, 0.9, 0.9)
	_thing.add_child(lit)


func _process(delta: float) -> void:
	if _world == null or _world.buried == null:
		return
	var find := _world.buried
	for n in find.patches.size():
		if _dug[n] == 0:
			_dig(n)
	if find.found_by < 0 or _t > RISE + SHOWN + SHRINK:
		return
	_t += delta
	var up := 1.0 - pow(1.0 - clampf(_t / RISE, 0.0, 1.0), 3.0)
	var gone := clampf((_t - RISE - SHOWN) / SHRINK, 0.0, 1.0)
	_thing.visible = gone < 1.0
	_thing.position = find.at + Vector3.UP * (up * HIGH + sin(_t * 2.4) * 0.05 * up)
	_thing.rotation.y = _t * SPIN
	_thing.scale = Vector3.ONE * maxf(0.01, minf(up, 1.0 - gone))


func _dig(n: int) -> void:
	var k := _world.buried.patches[n]
	for i in _world.dogs.size():
		if _world.buried.dug(i, k):
			_dug[n] = 1
			var s := _world.business.spots[k]
			var way := _world.dogs[i].facing
			var flat := Vector3(way.x, 0.0, way.z).normalized()
			var at := Vector3(s.center.x, s.top(), s.center.z)
			_holes.dig(at - flat * DugHoles.AHEAD, flat)
			return
