class_name BigCat
extends RefCounted
## The big bronze cat of the Rambla del Raval (docs/specs/raval.md), after
## Fernando Botero's: a loaf on four stumps, a small round face with its eyes
## wide open, and a tail like a rolled rug. It looks along +x from its plinth,
## one mesh inside its collider. Its shape is tools/sculpt/statues.py's.

const KIND := "big_cat"
const STONE := Color("#8d8a86")
const BASE := 0.22  # m, as in tools/sculpt/statues.py


## The one mesh for `s`, in its node's frame; null for another's kind.
static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if s.kind.id != KIND:
		return null
	if not meshes.has(KIND):
		var down := Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
		var t := ToyMesh.new()
		t.frame = down
		var stone := ToyMesh.paint(cache, "_cat_stone", STONE, 0.6)
		t.box(stone, Vector3(s.half.x * 2.0, BASE, s.half.z * 2.0), Vector3.UP * BASE * 0.5)
		var out := t.mesh()
		var st := SurfaceTool.new()
		st.append_from(Statues.mesh(KIND), 0, down)
		st.commit(out)
		out.surface_set_material(out.get_surface_count() - 1, Statues.bronze())
		meshes[KIND] = out
	return meshes[KIND]
