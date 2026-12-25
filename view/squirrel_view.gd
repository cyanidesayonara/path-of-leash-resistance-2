class_name SquirrelView
extends Node3D
## Red squirrels in the forest (docs/specs/collserola.md): one sits by a trunk
## with something in its paws; a dog who comes near sends it up the far side,
## where it flicks its tail and says what it thinks of her. Drawing only: the
## sim knows nothing of them.

const COUNT := 9
const APART := 17.0  # m between two of them
const NEAR := 5.0  # m
const FAR := 9.0  # m before it dares come down
const UP := 3.0  # m it climbs
const CLIMB := 5.0  # m/s
const DOWN := 1.1  # m/s
const FUR := Color("#b4552b")
const BELLY := Color("#efdcc0")
const EYE := Color("#17120f")

var _world: SimWorld
var _trees: Array[Solid] = []
var _bodies: Array[Node3D] = []
var _tails: Array[Node3D] = []
var _high := PackedFloat32Array()
var _turn := PackedFloat32Array()
var _at := 0.0


func bind(world: SimWorld) -> void:
	_world = world
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_trees.clear()
	_bodies.clear()
	_tails.clear()
	for s in world.solids:
		if _trees.size() == COUNT:
			break
		if s.kind.id != "tree" or s.half.y < 2.4:
			continue
		var near := func(o: Solid) -> bool: return o.center.distance_to(s.center) < APART
		if not _trees.any(near):
			_trees.append(s)
	_high.resize(_trees.size())
	_high.fill(0.0)
	_turn.resize(_trees.size())
	var meshes := _meshes()
	for k in _trees.size():
		var body := MeshInstance3D.new()
		body.mesh = meshes[0]
		add_child(body)
		var tail := MeshInstance3D.new()
		tail.mesh = meshes[1]
		tail.position = Vector3(0.0, 0.05, 0.09)
		body.add_child(tail)
		_bodies.append(body)
		_tails.append(tail)
		_turn[k] = float(absi(_trees[k].id.hash()) % 360) * PI / 180.0
	draw(0.0)


func draw(alpha: float) -> void:
	if _world == null or _trees.is_empty():
		return
	var t := (_world.tick + alpha) * SimClock.DT
	var dt := clampf(t - _at, 0.0, 0.1)
	_at = t
	for k in _trees.size():
		var s := _trees[k]
		var foot := Vector3(s.center.x, s.bottom(), s.center.z)
		var dog := _nearest(foot)
		var gap := Vector2(dog.x - foot.x, dog.z - foot.z).length()
		if gap < NEAR:
			_high[k] = minf(_high[k] + CLIMB * dt, UP)
			_turn[k] = lerp_angle(_turn[k], atan2(foot.x - dog.x, foot.z - dog.z) + 0.9, dt * 5.0)
		elif gap > FAR:
			_high[k] = maxf(_high[k] - DOWN * dt, 0.0)
		var out := Vector3(sin(_turn[k]), 0.0, cos(_turn[k]))
		var tail := _tails[k]
		var body := _bodies[k]
		if _high[k] > 0.05:  # flat to the bark, head up on the way up
			var up := Vector3.UP if gap < FAR else Vector3.DOWN
			body.transform = Transform3D(
				Basis.looking_at(up, out), foot + out * (s.radius() + 0.04) + Vector3.UP * _high[k]
			)
			tail.rotation.x = -0.5 + 0.5 * maxf(sin(t * 19.0), 0.0)
		else:
			var hop := 0.012 * absf(sin(t * 3.0 + k))
			var by := foot + out * (s.radius() + 0.32) + Vector3.UP * hop
			body.transform = Transform3D(Basis.looking_at(out.rotated(Vector3.UP, 1.2)), by)
			body.rotate_object_local(Vector3.RIGHT, 0.55)
			tail.rotation.x = 0.12 * sin(t * 2.6 + k)


func _nearest(p: Vector3) -> Vector3:
	var best := Vector3.INF
	for d in _world.dogs:
		if d.position.distance_squared_to(p) < best.distance_squared_to(p):
			best = d.position
	return best


## The squirrel facing -z, and its tail apart.
static func _meshes() -> Array[Mesh]:
	var cache: Dictionary[String, Material] = {}
	var fur := ToyMesh.paint(cache, "fur", FUR, 0.95)
	var belly := ToyMesh.paint(cache, "belly", BELLY, 0.95)
	var eye := ToyMesh.paint(cache, "eye", EYE, 0.2)
	var t := ToyMesh.new()
	t.ball(fur, 0.075, Vector3(0.0, 0.07, 0.04), Vector3(0.9, 1.0, 1.35), 10)
	t.ball(belly, 0.06, Vector3(0.0, 0.055, -0.01), Vector3(0.85, 0.9, 1.4), 9)
	t.ball(fur, 0.05, Vector3(0.0, 0.125, -0.1), Vector3(0.9, 0.95, 1.15), 10)
	for side: float in [-1.0, 1.0]:
		t.ball(eye, 0.011, Vector3(side * 0.037, 0.135, -0.125), Vector3.ONE, 7)
		var ear := Vector3(side * 0.03, 0.16, -0.08)
		t.tube(fur, PackedVector3Array([ear, ear + Vector3.UP * 0.05]), 0.011, 5)
		var paw := Vector3(side * 0.03, 0.06, -0.09)
		t.tube(fur, PackedVector3Array([paw, paw + Vector3(0.0, 0.0, -0.05)]), 0.014, 5)
		t.ball(fur, 0.04, Vector3(side * 0.05, 0.04, 0.07), Vector3(0.7, 1.0, 1.3), 7)
	var tail := ToyMesh.new()
	for k in 7:
		var f := k / 6.0
		var at := Vector3(0.0, 0.24 * sin(f * 1.9), 0.02 + 0.13 * sin(f * 2.7))
		tail.ball(fur, lerpf(0.035, 0.055, sin(PI * f)), at, Vector3(0.8, 1.0, 1.0), 8)
	return [t.mesh(), tail.mesh()] as Array[Mesh]
