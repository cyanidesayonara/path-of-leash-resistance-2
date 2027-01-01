class_name LayoutAudit
extends RefCounted
## Checks a built layout against its registry records: every solid has
## exactly one mesh, every mesh and collider belongs to a solid, and a
## collider exists exactly where the record says bodies are blocked; every
## loose prop is one rigid body with one mesh.
## PoLR 1 shipped 265 of 351 hydrants walk-through; this is why.

const ROUTE_SAMPLE := 0.25  # m between checked points along a route
## Kinds measured by what of them is in reach: they are wider over a head.
const EAVED: Array[String] = [
	"building", "giant_column", "works_silo", "lattice_mast", "stone_cross", "leaning_column"
]
## How far body-height dressing may overhang its collider before a body
## visibly sinks into it: under a dog's radius.
const DRESSING_SLACK := 0.2  # m
## Dressing no taller than a curb above the solid's foot (a tree pit) is
## ground cover, walked over.
const DRESSING_STEP := 0.12  # m
## How far a collider may reach past what is drawn at body height before a
## body visibly stops against nothing: under a dog's radius, as above.
const COLLIDER_SLACK := 0.2  # m
## A built collider's box against its solid's footprint: rounding only.
const COLLIDER_FIT := 0.01  # m
## A gap between two props narrower than a human but wide enough to press one
## into: pulled there by the leash they stood wedged for minutes (a cafe chair
## half a meter from its table).
const SLOT_FROM := 0.35  # m
const SLOT_TO := 0.6  # m, as wide as a human (HumanSim.RADIUS twice)
const SLOT_LONG := 0.15  # m of the two facing each other
const PROP_HALF := 1.5  # m, anything longer is a wall


static func audit(layout: Layout, root: Node) -> Array[String]:
	var problems: Array[String] = []
	var meshes: Dictionary[String, int] = {}
	var bodies: Dictionary[String, int] = {}
	var loose_meshes: Dictionary[String, int] = {}
	var rigid: Dictionary[String, int] = {}
	for n in _walk(root):
		if n.has_meta(GreyboxBuilder.LOOSE_META):
			var lid := str(n.get_meta(GreyboxBuilder.LOOSE_META))
			if n.has_meta(GreyboxBuilder.META):
				problems.append("%s: both a loose prop and a solid" % lid)
			if n is MeshInstance3D:
				loose_meshes[lid] = loose_meshes.get(lid, 0) + 1
			elif n is RigidBody3D:
				rigid[lid] = rigid.get(lid, 0) + 1
				problems.append_array(_loose_body(lid, n as RigidBody3D))
			continue
		if not n.has_meta(GreyboxBuilder.META):
			continue
		var id := str(n.get_meta(GreyboxBuilder.META))
		if n is MeshInstance3D:
			meshes[id] = meshes.get(id, 0) + 1
		elif n is StaticBody3D:
			bodies[id] = bodies.get(id, 0) + 1
	var known: Dictionary[String, bool] = {}
	var pieces: Dictionary[String, int] = {}
	for s in layout.solids:
		if s.piece_of != "" and s.kind.is_solid():
			pieces[s.piece_of] = pieces.get(s.piece_of, 0) + 1
	for s in layout.drawn():
		known[s.id] = true
		if meshes.get(s.id, 0) != 1:
			problems.append("%s: %d meshes, expected 1" % [s.id, meshes.get(s.id, 0)])
		var want: int = pieces.get(s.id, 1 if s.kind.is_solid() else 0)
		if bodies.get(s.id, 0) != want:
			problems.append(
				"%s (%s): %d colliders, expected %d" % [s.id, s.kind.id, bodies.get(s.id, 0), want]
			)
	for s in layout.loose:
		known[s.id] = true
		if loose_meshes.get(s.id, 0) != 1 or rigid.get(s.id, 0) != 1:
			problems.append(
				(
					"%s (%s): %d rigid bodies and %d meshes, expected 1 each"
					% [s.id, s.kind.id, rigid.get(s.id, 0), loose_meshes.get(s.id, 0)]
				)
			)
	for id: String in meshes.keys() + bodies.keys() + loose_meshes.keys() + rigid.keys():
		if not known.has(id):
			problems.append("%s: geometry with no registry solid" % id)
	problems.append_array(routes(layout))
	problems.append_array(LedgeAudit.problems(layout))
	problems.append_array(dressing_inside(layout, root))
	problems.append_array(collider_drawn(layout, root))
	return problems


## Dressing a body can reach stays over its solid's footprint: a fountain
## basin drawn 5.6 m wide on a 2.4 m kiosk let the dog walk through the
## stone (PR 87's playtest). Every drawn part counts, the solid's own mesh
## included. Parts above a standing human, flat ground cover, and dressing
## on kinds that block nothing may overhang freely. A bar (a handrail) is
## checked whole, at any height.
static func dressing_inside(layout: Layout, root: Node) -> Array[String]:
	var problems: Array[String] = []
	for pair in _blocking(layout, root):
		var s: Solid = pair[0]
		var node: Node3D = pair[1]
		for part in _reachable(s, node):
			var box: AABB = part[1]
			var over := maxf(
				maxf(-box.position.x, box.end.x) - s.half.x,
				maxf(-box.position.z, box.end.z) - s.half.z
			)
			if over > DRESSING_SLACK:
				problems.append(
					(
						"%s (%s): dressing %s reaches %.2f m past its collider at body height"
						% [s.id, s.kind.id, part[0], over]
					)
				)
	return problems


## The reverse (backlog T15): a collider reaches no farther than what is
## drawn at body height, on each side, so nothing stops a body in thin air
## beside a slim post or short of a bench's drawn edge. Also checks that
## the built collider is the solid's footprint, which is what the sim
## blocks. Drawn parts are measured by their enclosing boxes: a part turned
## in its frame reads a little wider than it is drawn.
static func collider_drawn(layout: Layout, root: Node) -> Array[String]:
	var problems: Array[String] = []
	for pair in _blocking(layout, root):
		var s: Solid = pair[0]
		var node: Node3D = pair[1]
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for part in _reachable(s, node):
			if part[0] == BarcelonaDressing.RAIL_LEGS:
				continue  # posts end to end would hide a rail drawn short
			var box: AABB = part[1]
			lo = lo.min(Vector2(box.position.x, box.position.z))
			hi = hi.max(Vector2(box.end.x, box.end.z))
		var short := maxf(
			maxf(s.half.x + lo.x, s.half.x - hi.x), maxf(s.half.z + lo.y, s.half.z - hi.y)
		)
		problems.append_array(_built_collider(s, node))
		if short > COLLIDER_SLACK:
			problems.append(
				(
					"%s (%s): its collider reaches %.2f m past what is drawn at body height"
					% [s.id, s.kind.id, short]
				)
			)
	return problems


## The collider GreyboxBuilder built under `node` spans the solid's
## footprint: a builder slip (a bar's collider left upright) fails here.
static func _built_collider(s: Solid, node: Node3D) -> Array[String]:
	for c in node.get_children():
		if not c is StaticBody3D:
			continue
		for cs in c.get_children():
			if not cs is CollisionShape3D:
				continue
			var col: CollisionShape3D = cs
			var body: StaticBody3D = c
			var box := body.transform * col.transform * col.shape.get_debug_mesh().get_aabb()
			var want := AABB(-s.half, s.half * 2.0)
			if not (
				box.grow(COLLIDER_FIT).encloses(want) and want.grow(COLLIDER_FIT).encloses(box)
			):
				return [
					(
						"%s (%s): its built collider %s is not its footprint %s"
						% [s.id, s.kind.id, box, want]
					)
				]
	return []


## [solid, its node] for every solid that blocks bodies, ground aside.
static func _blocking(layout: Layout, root: Node) -> Array[Array]:
	var by_id: Dictionary[String, Solid] = {}
	for s in layout.solids:
		by_id[s.id] = s
	var out: Array[Array] = []
	for node in root.get_children():
		if not node.has_meta(GreyboxBuilder.META) or not node is Node3D:
			continue
		var s: Solid = by_id.get(str(node.get_meta(GreyboxBuilder.META)), null)
		if s == null or s.kind.shape == KindRecord.Shape.GROUND or not s.kind.is_solid():
			continue
		out.append([s, node])
	return out


## The drawn parts of `s` a body can reach: between ground cover and a
## standing human's head, or all of a bar.
static func _reachable(s: Solid, node: Node3D) -> Array[Array]:
	var out: Array[Array] = []
	var bar := s.kind.shape == KindRecord.Shape.BAR
	var reach := -s.half.y + HumanSim.HEIGHT
	for part in _dressing(node, Transform3D.IDENTITY):
		var box: AABB = part[1]
		if not bar and (box.position.y >= reach or box.end.y <= -s.half.y + DRESSING_STEP):
			continue
		if s.kind.id in EAVED and part[2] is ArrayMesh:
			var houses: ArrayMesh = part[2]
			out.append([part[0], _below(houses, box, reach)])
			continue
		out.append(part)
	return out


## What of a building's houses stands under `reach`: their eaves do not, nor
## does a great column's capital. The
## mesh sits at its node's origin, so its frame is the solid's.
static func _below(mesh: ArrayMesh, box: AABB, reach: float) -> AABB:
	var out := AABB()
	var none := true
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var at := corners(arrays)
		for i in range(0, at.size() - 2, 3):
			if minf(at[i].y, minf(at[i + 1].y, at[i + 2].y)) >= reach:
				continue
			for k in 3:
				out = AABB(at[i + k], Vector3.ZERO) if none else out.expand(at[i + k])
				none = false
	return box if none else out


## A surface's triangles, three points each, whether it is indexed or not.
static func corners(arrays: Array) -> PackedVector3Array:
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if typeof(arrays[Mesh.ARRAY_INDEX]) != TYPE_PACKED_INT32_ARRAY:
		return at
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if order.is_empty():
		return at
	var out := PackedVector3Array()
	out.resize(order.size())
	for i in order.size():
		out[i] = at[order[i]]
	return out


## [name, AABB in the solid node's frame, mesh] for every mesh drawn under n, the
## solid's own included.
static func _dressing(n: Node3D, xf: Transform3D) -> Array[Array]:
	var out: Array[Array] = []
	for c in n.get_children():
		if not c is Node3D:
			continue
		var c3: Node3D = c
		var cx := xf * c3.transform
		if c3 is MeshInstance3D:
			var mi: MeshInstance3D = c3
			if mi.mesh != null:
				out.append([String(mi.name), cx * mi.get_aabb(), mi.mesh])
		out.append_array(_dressing(c3, cx))
	return out


## Every route a human walks clears the solids by their radius, for every
## pair (each walks it shifted by SimWorld.PAIR_OFFSET): a route through a
## bin held the human against it once the leash could push them (found
## adding the rope, backlog 14).
static func routes(layout: Layout) -> Array[String]:
	var problems: Array[String] = []
	# the bollards that rise may stand in the way: half the time they do not
	var standing := SolidGrid.new(
		layout.solids.filter(func(s: Solid) -> bool: return s.kind.id != PilonaSim.KIND)
	)
	for name: String in layout.route_names():
		# a passerby walks it, and no second player's human beside them
		for pair in 1 if name.begins_with("crowd_") else SimWorld.MAX_PAIRS:
			problems.append_array(_route_clear(layout, standing, name, pair))
	return problems


static func _route_clear(
	layout: Layout, standing: SolidGrid, name: String, pair: int
) -> Array[String]:
	var problems: Array[String] = []
	var route := layout.route(name)
	var shift := SimWorld.PAIR_OFFSET * pair
	for i in range(1, route.size()):
		var a := route[i - 1] + shift
		var b := route[i] + shift
		var steps := maxi(1, ceili(a.distance_to(b) / ROUTE_SAMPLE))
		for k in steps + 1:
			var p := a.lerp(b, float(k) / steps)
			if Collide.push_out_near(standing, p, HumanSim.RADIUS, HumanSim.HEIGHT) != p:
				problems.append(
					(
						"route %s, pair %d: blocked near (%.1f, %.1f) between points %d and %d"
						% [name, pair + 1, p.x, p.z, i - 1, i]
					)
				)
				break
	return problems


## Pairs of props a human can be wedged between.
static func slots(layout: Layout) -> Array[String]:
	var props: Array[Solid] = []
	for s in layout.solids:
		if s.kind.shape == KindRecord.Shape.BOX and s.kind.is_solid():
			if maxf(s.half.x, s.half.z) <= PROP_HALF:
				props.append(s)
	var problems: Array[String] = []
	for i in props.size():
		var a := _footprint(props[i])
		for k in range(i + 1, props.size()):
			if absf(props[i].bottom() - props[k].bottom()) > HumanSim.HEIGHT:
				continue
			var b := _footprint(props[k])
			var gap := (b.get_center() - a.get_center()).abs() - (a.size + b.size) * 0.5
			var across := maxf(gap.x, gap.y)
			if minf(gap.x, gap.y) < -SLOT_LONG and across > SLOT_FROM and across < SLOT_TO:
				problems.append("%s and %s: a %.2f m slot" % [props[i].id, props[k].id, across])
	return problems


static func _footprint(s: Solid) -> Rect2:
	var c := absf(s.cos_yaw)
	var n := absf(s.sin_yaw)
	var half := Vector2(s.half.x * c + s.half.z * n, s.half.x * n + s.half.z * c)
	return Rect2(Vector2(s.center.x, s.center.z) - half, half * 2.0)


## A loose body falls through nothing and rests on nothing it should not:
## one collider, on the loose layer.
static func _loose_body(id: String, body: RigidBody3D) -> Array[String]:
	var problems: Array[String] = []
	var shapes := 0
	for c in body.get_children():
		if c is CollisionShape3D:
			shapes += 1
	if shapes != 1:
		problems.append("%s: %d colliders on its rigid body, expected 1" % [id, shapes])
	if body.collision_layer != GreyboxBuilder.LAYER_LOOSE:
		problems.append("%s: rigid body not on the loose physics layer" % id)
	return problems


static func _walk(n: Node) -> Array[Node]:
	var out: Array[Node] = [n]
	for c in n.get_children():
		out.append_array(_walk(c))
	return out
