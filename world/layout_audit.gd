class_name LayoutAudit
extends RefCounted
## Checks a built layout against its registry records: every solid has
## exactly one mesh, every mesh and collider belongs to a solid, and a
## collider exists exactly where the record says bodies are blocked.
## PoLR 1 shipped 265 of 351 hydrants walk-through; this is why.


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
	return problems


static func _walk(n: Node) -> Array[Node]:
	var out: Array[Node] = [n]
	for c in n.get_children():
		out.append_array(_walk(c))
	return out
