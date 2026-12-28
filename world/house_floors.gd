class_name HouseFloors
extends RefCounted
## The floors of the houses, one mesh for a whole barri: seen when a house in the
## camera's way turns see-through (OcclusionFader), where the pale ground the city
## stands on would shine up out of it.

const TILE := Color("#96654a")
const OTHER := Color("#7f523d")
const LOW := 0.03  # m under the street, whose paving goes in under the walls
const IN := 0.25  # m in from the walls


static func add(root: Node3D, layout: Layout) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for b in layout.drawn():
		if b.kind.id == "building":
			_lay(st, b)
			any = true
	if not any:
		return
	var tiles := Paving.make("square", TILE, 0.3)
	tiles.other = OTHER
	var floors := MeshInstance3D.new()
	floors.name = "HouseFloors"
	floors.mesh = st.commit()
	floors.material_override = tiles.material(false)
	floors.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(floors)


## One house's, as its walls run.
static func _lay(st: SurfaceTool, b: Solid) -> void:
	var y := Houses.foot(b) - LOW
	var half := Vector2(b.half.x, b.half.z) - Vector2(IN, IN)
	var xs := PackedFloat64Array([-half.x, half.x])
	var zs := PackedFloat64Array([-half.y, half.y])
	if b.bend != null:
		var c := b.center
		xs = b.bend.turns(true, c.x - half.x, c.x + half.x)
		zs = b.bend.turns(false, c.z - half.y, c.z + half.y)
	for i in range(1, xs.size()):
		for k in range(1, zs.size()):
			var q: Array[Vector3] = []
			for p: Vector2 in [
				Vector2(xs[i - 1], zs[k - 1]),
				Vector2(xs[i], zs[k - 1]),
				Vector2(xs[i], zs[k]),
				Vector2(xs[i - 1], zs[k])
			]:
				var at := Vector3(p.x, y, p.y)
				if b.bend != null:
					q.append(b.bend.carry(at))
				else:
					var turned := Basis(Vector3.UP, b.yaw) * Vector3(p.x, 0.0, p.y)
					q.append(turned + Vector3(b.center.x, y, b.center.z))
			for corner: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.UP)
				st.add_vertex(q[corner])
