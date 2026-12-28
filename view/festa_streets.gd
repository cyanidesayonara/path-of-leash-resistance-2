class_name FestaStreets
extends RefCounted
## Gràcia's streets for its Festa Major (docs/specs/festa-de-gracia.md, The
## streets): between two rows of houses, cords from wall to wall with a
## street's own theme hanging from them, over everybody's heads. Drawn only:
## the sim and the leash know nothing of it.

const SHADER: Shader = preload("res://view/shaders/hung.gdshader")
const WIDTHS := Vector2(6.0, 12.0)  # m between the houses of a street worth it
const SHORTEST := 16.0  # m
const EVERY := 1.9  # m from cord to cord
const ENDS := 1.5  # m kept free at either end
const WALLS := 1.15  # m kept free by either wall
const ACROSS := 1.5  # m from one thing to the next on a cord
const HOOKS := 7.0  # m over the ground, where the cords leave the walls
const SAG := 0.9  # m
const LOWEST := 3.3  # m over the ground, the foot of the lowest thing
const DROP := 1.7  # m of string at most, by the walls
const TALLEST := 1.1  # m, of what hangs
const GATE := 1.7  # times the size, for the ones over a street's ends
const RANGE := 130.0  # m
const CORD := Color("#4a4550")


## A street between houses: `rect` on the ground, long along z or x.
class Street:
	var rect := Rect2()
	var ground := 0.0
	var theme := FestaShapes.Motif.SEA
	var bend: Bend = null

	func along_z() -> bool:
		return rect.size.y > rect.size.x

	## How far its middle is off to the side, `z` m along it from its own middle.
	func aside(z: float) -> float:
		if bend == null:
			return 0.0
		var mid := rect.get_center()
		if along_z():
			return bend.off(mid.x, mid.y + z).x
		return -bend.off(mid.x + z, mid.y).y  # its own x runs north


## The streets of a layout, in reading order, each with a theme of its own
## until they run out.
static func streets(layout: Layout) -> Array[Street]:
	var houses: Array[Rect2] = []
	for s in layout.drawn():
		if s.kind.id == "building":
			houses.append(GreyboxBuilder.footprint(s))
	var out: Array[Street] = []
	for a in houses:
		for b in houses:
			for gap: Rect2 in [_between_x(a, b), _between_z(a, b)]:
				if minf(gap.size.x, gap.size.y) < WIDTHS.x:
					continue
				if (
					minf(gap.size.x, gap.size.y) > WIDTHS.y
					or maxf(gap.size.x, gap.size.y) < SHORTEST
				):
					continue
				var one := Street.new()
				one.rect = gap
				one.ground = _ground(layout, gap)
				for street in layout.bent:
					if street.bend.rect.has_point(gap.get_center()):
						one.bend = street.bend
				out.append(one)
	out.sort_custom(
		func(p: Street, q: Street) -> bool:
			var c := p.rect.get_center()
			var d := q.rect.get_center()
			return c.y > d.y if absf(c.y - d.y) > 0.5 else c.x < d.x
	)
	for k in out.size():
		out[k].theme = (k % FestaShapes.Motif.size()) as FestaShapes.Motif
	return out


## Everything over the streets of `layout`, in `paper` (material()).
static func build(layout: Layout, paper: ShaderMaterial) -> Node3D:
	var root := Node3D.new()
	root.name = "FestaStreets"
	for s in streets(layout):
		_hang(root, s, paper)
	return root


static func material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	return m


static func _between_x(a: Rect2, b: Rect2) -> Rect2:
	var lo := maxf(a.position.y, b.position.y)
	var hi := minf(a.end.y, b.end.y)
	return Rect2(a.end.x, lo, maxf(0.0, b.position.x - a.end.x), maxf(0.0, hi - lo))


static func _between_z(a: Rect2, b: Rect2) -> Rect2:
	var lo := maxf(a.position.x, b.position.x)
	var hi := minf(a.end.x, b.end.x)
	return Rect2(lo, a.end.y, maxf(0.0, hi - lo), maxf(0.0, b.position.y - a.end.y))


static func _ground(layout: Layout, gap: Rect2) -> float:
	var top := layout.ground_y
	for s in layout.solids:
		if s.kind.shape == KindRecord.Shape.GROUND:
			if GreyboxBuilder.footprint(s).has_point(gap.get_center()):
				top = maxf(top, s.top())
	return top


## The street's own frame: its middle on the ground, -z to +z along it.
static func frame_of(s: Street) -> Transform3D:
	var mid := s.rect.get_center()
	var turn := Basis.IDENTITY if s.along_z() else Basis(Vector3.UP, PI * 0.5)
	return Transform3D(turn, Vector3(mid.x, s.ground, mid.y))


## Where each of the theme's `kinds` things hangs in the street's frame, one
## list to a kind; the cords and strings go into `cords`.
static func places(s: Street, kinds: int, cords: ToyMesh) -> Array[Array]:
	var out: Array[Array] = []
	for _k in kinds:
		out.append([])
	var wide := minf(s.rect.size.x, s.rect.size.y)
	var long := maxf(s.rect.size.x, s.rect.size.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("festa %d %d" % [roundi(s.rect.position.x), roundi(s.rect.position.y)])
	var line := FestaShapes.ink(CORD)
	var rows := floori((long - ENDS * 2.0) / EVERY) + 1
	var each := maxi(2, floori((wide - WALLS * 2.0) / ACROSS))
	for r in rows:
		var z := (r - (rows - 1) * 0.5) * EVERY
		var aside := Vector3.RIGHT * s.aside(z)
		var points := PackedVector3Array()
		for k in 9:
			points.append(aside + _on_cord(k / 4.0 - 1.0, wide, z))
		cords.tube(line, points, 0.009, 3)
		var gate := r == 0 or r == rows - 1
		var count := 3 if gate else each
		for k in count:
			var free := WALLS * (GATE * 0.8 if gate else 1.0)
			var share := lerpf(-1.0, 1.0, k / float(count - 1)) * (1.0 - 2.0 * free / wide)
			var from := aside + _on_cord(share, wide, z)
			var size := GATE if gate else rng.randf_range(0.8, 1.15)
			var room := from.y - LOWEST - TALLEST * size
			var drop := minf(DROP * share * share + rng.randf_range(0.05, 0.4), maxf(0.0, room))
			var at := from + Vector3.DOWN * drop
			cords.tube(line, PackedVector3Array([from, at]), 0.007, 3)
			var face := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size)
			out[(k + r * 3) % kinds].append(Transform3D(face, at))
	return out


static func _hang(root: Node3D, s: Street, mat: ShaderMaterial) -> void:
	var things := FestaShapes.of(s.theme)
	var cords := ToyMesh.new()
	var spots := places(s, things.size(), cords)
	var strings := MeshInstance3D.new()
	strings.mesh = FestaShapes.baked(cords, false)
	_add(root, strings, s, mat)
	for t in things.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = things[t]
		mm.instance_count = spots[t].size()
		for i in spots[t].size():
			var spot: Transform3D = spots[t][i]
			mm.set_instance_transform(i, spot)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		_add(root, node, s, mat)


## The cord at `share` of the way from the middle to a wall (-1 to 1).
static func _on_cord(share: float, wide: float, z: float) -> Vector3:
	return Vector3(share * wide * 0.5, HOOKS - SAG * (1.0 - share * share), z)


static func _add(root: Node3D, node: GeometryInstance3D, s: Street, mat: ShaderMaterial) -> void:
	node.transform = frame_of(s)
	node.material_override = mat
	node.visibility_range_end = RANGE
	root.add_child(node)
