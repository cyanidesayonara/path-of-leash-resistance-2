class_name LayoutAudit
extends RefCounted
## Checks a built layout against its registry records: every solid has
## exactly one mesh, every mesh and collider belongs to a solid, and a
## collider exists exactly where the record says bodies are blocked.
## PoLR 1 shipped 265 of 351 hydrants walk-through; this is why.

const ROUTE_SAMPLE := 0.25  # m between checked points along a route


static func audit(layout: Layout, root: Node) -> Array[String]:
	var problems: Array[String] = []
	var meshes: Dictionary[String, int] = {}
	var bodies: Dictionary[String, int] = {}
	for n in _walk(root):
		if not n.has_meta(GreyboxBuilder.META):
			continue
		var id := str(n.get_meta(GreyboxBuilder.META))
		if n is MeshInstance3D:
			meshes[id] = meshes.get(id, 0) + 1
		elif n is StaticBody3D:
			bodies[id] = bodies.get(id, 0) + 1
	var known: Dictionary[String, bool] = {}
	for s in layout.solids:
		known[s.id] = true
		if meshes.get(s.id, 0) != 1:
			problems.append("%s: %d meshes, expected 1" % [s.id, meshes.get(s.id, 0)])
		var want := 1 if s.kind.is_solid() else 0
		if bodies.get(s.id, 0) != want:
			problems.append(
				"%s (%s): %d colliders, expected %d" % [s.id, s.kind.id, bodies.get(s.id, 0), want]
			)
	for id: String in meshes.keys() + bodies.keys():
		if not known.has(id):
			problems.append("%s: geometry with no registry solid" % id)
	problems.append_array(routes(layout))
	return problems


## Every route a human walks clears the solids by their radius, for every
## pair (each walks it shifted by SimWorld.PAIR_OFFSET): a route through a
## bin held the human against it once the leash could push them (found
## adding the rope, backlog 14).
static func routes(layout: Layout) -> Array[String]:
	var problems: Array[String] = []
	for name: String in layout.route_names():
		for pair in SimWorld.MAX_PAIRS:
			problems.append_array(_route_clear(layout, name, pair))
	return problems


static func _route_clear(layout: Layout, name: String, pair: int) -> Array[String]:
	var problems: Array[String] = []
	var route := layout.route(name)
	var shift := SimWorld.PAIR_OFFSET * pair
	for i in range(1, route.size()):
		var a := route[i - 1] + shift
		var b := route[i] + shift
		var steps := maxi(1, ceili(a.distance_to(b) / ROUTE_SAMPLE))
		for k in steps + 1:
			var p := a.lerp(b, float(k) / steps)
			if Collide.push_out(layout.solids, p, HumanSim.RADIUS, HumanSim.HEIGHT) != p:
				problems.append(
					(
						"route %s, pair %d: blocked near (%.1f, %.1f) between points %d and %d"
						% [name, pair + 1, p.x, p.z, i - 1, i]
					)
				)
				break
	return problems


static func _walk(n: Node) -> Array[Node]:
	var out: Array[Node] = [n]
	for c in n.get_children():
		out.append_array(_walk(c))
	return out
