class_name RopeView
extends Node3D
## Each leash as one tube mesh (docs/specs/rope.md, Drawing it), ported from
## the walk's ropeTube.ts: a Catmull-Rom curve through the rope's points,
## swept by a small ring with parallel-transport frames, rewritten every
## frame into one ArrayMesh surface. Reads the sim and never writes it.
## Heights are the sim's (backlog 15); only the collar end is moved, out to
## the collar's place ahead of the dog.

const SIDES := 6
const RADIUS := 0.018  # m
const RINGS_PER_SEGMENT := 3
const COLORS: Array[Color] = [Color("#ffb020"), Color("#1fc9b7")]  # saffron, turquoise
const TENSION_COLOR := Color("#ff4d2e")
const YANK_COLOR := Color("#ff2a6d")
const WHIRL_COLOR := Color("#00f5d4")
## Leash kinds (LeashKind): a chain is steel tinted by its pair's color; a
## bungee is a fat cord that thins as it stretches, so the stored pull shows.
const STEEL := Color("#5f6b78")
const CHAIN_TINT := 0.25
const CHAIN_RADIUS := 0.028  # m
const BUNGEE_RADIUS := 0.03  # m
## With no bodies to ask, the collar sits this far ahead of the dog's centre; the
## sim clips the rope on above her centre (DogSim.collar()).
const COLLAR_FORWARD := 0.29  # m
const COLLAR_RISE := 0.13  # m above the sim's clip, up to the collar
## Points from the dog end that bend out from her centre to her collar.
const COLLAR_BEND := 6
## A slack leash on the ground folds point by point in the sim. Drawn, what touches
## nothing is eased toward its neighbors this many times, so it lies in curves.
const EASES := 3
## A leash that ducks (RopeSim.ducks) hangs this far below the seat, from
## this far outside its edge.
const UNDER_BY := 0.05  # m
const LEASH_PAD := 0.3  # m

var _world: SimWorld
var _bodies: CapsuleView  # whose collars the ropes end at, drawn first
var _meshes: Array[MeshInstance3D] = []
var _prev: Array[PackedVector3Array] = []
var _prev_dog: PackedVector3Array = []
var _prev_facing: PackedVector3Array = []
var _prev_hand: PackedVector3Array = []
## The surface arrays, built once; only the vertex and normal arrays change.
var _arrays := []
var _index := PackedInt32Array()
var _ctl := PackedVector3Array()
var _center := PackedVector3Array()
var _pos := PackedVector3Array()
var _nor := PackedVector3Array()
var _uv := PackedVector2Array()
## Each pair's leash color, its tube radius, and whether it thins as it stretches.
var _base: Array[Color] = []
var _radius := RADIUS
var _thins := false


func bind(world: SimWorld, bodies: CapsuleView = null) -> void:
	_world = world
	_bodies = bodies
	var chain := world.leash == "chain"
	_thins = world.leash == "bungee"
	_radius = CHAIN_RADIUS if chain else (BUNGEE_RADIUS if _thins else RADIUS)
	var rings := ring_count(RopeSim.N)
	_index = tube_index(rings, SIDES)
	_ctl.resize(RopeSim.N)
	_center.resize(rings)
	_pos.resize(rings * SIDES)
	_nor.resize(rings * SIDES)
	_uv = tube_uv(rings, SIDES)
	_arrays.resize(Mesh.ARRAY_MAX)
	_arrays[Mesh.ARRAY_INDEX] = _index
	_arrays[Mesh.ARRAY_TEX_UV] = _uv
	var braid_tex := _braid_texture()
	for i in world.ropes.size():
		var mi := MeshInstance3D.new()
		mi.mesh = ArrayMesh.new()
		var m := StandardMaterial3D.new()
		var color := COLORS[i % COLORS.size()]
		if chain:
			color = STEEL.lerp(color, CHAIN_TINT)
		_base.append(color)
		m.albedo_color = color
		m.albedo_texture = null if chain else braid_tex
		m.roughness = 0.35 if chain else 0.55
		m.metallic = 0.75 if chain else 0.0
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 0.08 if chain else 0.22
		mi.material_override = m
		add_child(mi)
		_meshes.append(mi)
	before_step()


## Outlines every leash (Look, backlog 20): its tube grown by `grow` (m) in
## `color` where nothing nearer covers it; 0 for none.
func set_outline(grow: float, color: Color) -> void:
	for mi in _meshes:
		var m := mi.material_override as StandardMaterial3D
		if grow > 0.0:
			m.stencil_mode = BaseMaterial3D.STENCIL_MODE_OUTLINE
			m.stencil_outline_thickness = grow
			m.stencil_color = color
		else:
			m.stencil_mode = BaseMaterial3D.STENCIL_MODE_DISABLED


## Call before each sim step: remembers where every rope was.
func before_step() -> void:
	_prev.clear()
	_prev_dog.clear()
	_prev_facing.clear()
	_prev_hand.clear()
	for i in _world.ropes.size():
		_prev.append(_world.ropes[i].points.duplicate())
		_prev_dog.append(_world.dogs[i].collar())
		_prev_facing.append(_world.dogs[i].facing)
		_prev_hand.append(_world.humans[i].hand())


func draw(alpha: float) -> void:
	for i in _world.ropes.size():
		_draw_rope(i, alpha)


func _draw_rope(i: int, alpha: float) -> void:
	var rope := _world.ropes[i]
	var clip := _prev_dog[i].lerp(_world.dogs[i].collar(), alpha)
	var facing := _prev_facing[i].slerp(_world.dogs[i].facing, alpha)
	var hand := _prev_hand[i].lerp(_world.humans[i].hand(), alpha)
	var last := RopeSim.N - 1
	var out := facing * COLLAR_FORWARD + Vector3.UP * COLLAR_RISE
	if _bodies != null:
		out = _bodies.clip_leash(i, rope.points[COLLAR_BEND]) - clip
	for k in RopeSim.N:
		var p := _prev[i][k].lerp(rope.points[k], alpha)
		if k == 0:
			p = clip + out
		elif k == last:
			p = hand
		elif k < COLLAR_BEND:
			p += out * (1.0 - float(k) / COLLAR_BEND)
		_ctl[k] = p
	if not rope.whirl:
		ease_free(_ctl, rope.touch)
	if rope.ducks:  # last: easing would lift it into the seat it runs under
		_duck(_ctl, LEASH_PAD)
	sample_catmull_rom(_ctl, _center)
	if rope.ducks:  # the curve between two points, too
		_duck(_center, _radius)
	if _bodies != null:
		_bodies.wear_leash(i, _center, _radius)
	var radius := _radius / sqrt(maxf(1.0, rope.stretch)) if _thins else _radius
	write_tube(_center, radius, _pos, _nor)
	_arrays[Mesh.ARRAY_VERTEX] = _pos
	_arrays[Mesh.ARRAY_NORMAL] = _nor
	# A rebuilt surface: about 280 vertices, well under 0.1 ms (the rope
	# research). Updating vertex regions in place waits on Godot's packed
	# vertex layout being checked.
	var mesh := _meshes[i].mesh as ArrayMesh
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays)
	if i < _world.tugs.size():
		var mat := _meshes[i].material_override as StandardMaterial3D
		var base := _base[i]
		var tug := _world.tugs[i]
		if rope.whirl:
			mat.albedo_color = WHIRL_COLOR
		elif tug.state == TugSim.Conv.YANK:
			mat.albedo_color = YANK_COLOR
		else:
			var f := clampf(tug.tension / TugSim.TENSION_CAP, 0.0, 1.0)
			mat.albedo_color = base.lerp(TENSION_COLOR, f)


## Keeps `line` below what it runs under, and within `pad` of.
func _duck(line: PackedVector3Array, pad: float) -> void:
	for k in range(1, line.size() - 1):
		line[k].y = minf(line[k].y, Headroom.over(_world.solid_grid, line[k], pad) - UNDER_BY)


## The middle of the leash last drawn, collar to hand.
func center_line() -> PackedVector3Array:
	return _center


## Rings for n control points: two a segment, so the tube passes every point.
static func ring_count(n: int) -> int:
	return RINGS_PER_SEGMENT * (n - 1) + 1


## Triangles for an open tube of `rings` rings of `sides` vertices, facing
## outward. Clockwise is front in Godot, so the order is the walk's
## (three.js, counter-clockwise) reversed.
static func tube_uv(rings: int, sides: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(rings * sides)
	for r in rings:
		var v := float(r) / float(maxi(rings - 1, 1)) * 18.0
		for s in sides:
			var u := float(s) / float(sides)
			out[r * sides + s] = Vector2(u, v)
	return out


## Procedural woven-cord texture so the hero rope reads as braided cord.
static func _braid_texture() -> ImageTexture:
	var sz := 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in sz:
		for x in sz:
			var u := float(x) / float(sz)
			var v := float(y) / float(sz)
			var a := sin((u * 2.0 + v * 2.0) * TAU)
			var b := sin((u * 2.0 - v * 2.0) * TAU)
			var weave := 0.82 + 0.18 * (0.5 + 0.25 * (a + b))
			var stripe := 1.0 if sin((u + v * 1.0) * TAU) > 0.65 else 0.0
			var c := Color(weave, weave * (1.0 - 0.2 * stripe), weave * (1.0 - 0.35 * stripe), 1.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func tube_index(rings: int, sides: int) -> PackedInt32Array:
	var idx := PackedInt32Array()
	for r in rings - 1:
		for j in sides:
			var a := r * sides + j
			var b := r * sides + (j + 1) % sides
			idx.append_array([a, a + sides, b, b, a + sides, b + sides])
	return idx


## Eases the points of `line` that touch nothing, nor have a neighbor that does.
static func ease_free(line: PackedVector3Array, touch: PackedInt32Array) -> void:
	for _k in EASES:
		var was := line[0]
		for i in range(1, line.size() - 1):
			var here := line[i]
			if touch[i - 1] < 0 and touch[i] < 0 and touch[i + 1] < 0:
				line[i] = here * 0.5 + (was + line[i + 1]) * 0.25
			was = here


## A uniform Catmull-Rom spline through src, sampled into out; mirrored
## phantom points keep it straight at the ends.
static func sample_catmull_rom(src: PackedVector3Array, out: PackedVector3Array) -> void:
	var n := src.size()
	var rings := out.size()
	for r in rings:
		var u := float(r) / (rings - 1) * (n - 1)
		var i := mini(n - 2, floori(u))
		var s := u - i
		var p1 := src[i]
		var p2 := src[i + 1]
		var p0 := src[i - 1] if i > 0 else 2.0 * p1 - p2
		var p3 := src[i + 2] if i + 2 < n else 2.0 * p2 - p1
		out[r] = (
			0.5
			* (
				2.0 * p1
				+ (p2 - p0) * s
				+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * s * s
				+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * s * s * s
			)
		)


## Sweeps a ring of SIDES vertices along the centres. Each ring's frame is
## carried from the last (projected off the new tangent), so the tube never
## twists or flips at a bend.
static func write_tube(
	center: PackedVector3Array, radius: float, pos: PackedVector3Array, nor: PackedVector3Array
) -> void:
	var rings := center.size()
	var tangent := Vector3.RIGHT
	var normal := Vector3.UP
	for i in rings:
		var d := center[mini(rings - 1, i + 1)] - center[maxi(0, i - 1)]
		if d.length() > 1e-6:
			tangent = d.normalized()
		if i == 0:
			normal = _seed(tangent)
		normal -= tangent * normal.dot(tangent)
		if normal.length() < 1e-6:
			normal = _seed(tangent)
			normal -= tangent * normal.dot(tangent)
		normal = normal.normalized()
		var binormal := tangent.cross(normal)
		for j in SIDES:
			var ang := float(j) / SIDES * TAU
			var o := normal * cos(ang) + binormal * sin(ang)
			pos[i * SIDES + j] = center[i] + o * radius
			nor[i * SIDES + j] = o


## The world axis least aligned with the tangent.
static func _seed(tangent: Vector3) -> Vector3:
	return Vector3.UP if absf(tangent.y) < 0.9 else Vector3.RIGHT
