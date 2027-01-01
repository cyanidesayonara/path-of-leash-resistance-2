class_name PaleCliffs
extends RefCounted
## The edge of the land round a barri (docs/specs/skyline.md, PaleCity).


## The rock down both sides of the barri `b` and behind it, where the land round
## it lies higher: else a low camera looks in under that land's open edge.
static func mesh(b: Rect2, around: BarriAround) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := PackedFloat32Array([b.position.y, b.end.y])
	for bend in around.relief:
		if bend.x > b.position.y and bend.x < b.end.y:
			rows.append(bend.x)
	rows.sort()
	for r in rows.size() - 1:
		for side: float in [-1.0, 1.0]:
			var x := b.position.x if side < 0.0 else b.end.x
			var ends: Array[Vector3] = [Vector3(x, 0.0, rows[r]), Vector3(x, 0.0, rows[r + 1])]
			if side < 0.0:
				ends.reverse()
			_cliff(st, ends, Vector3.LEFT * side)
	var back: Array[Vector3] = [
		Vector3(b.position.x, 0.0, b.position.y), Vector3(b.end.x, 0.0, b.position.y)
	]
	_cliff(st, back, Vector3.BACK)
	return st.commit()


## From `ends`[0] to [1], left to right as it is seen; the shader lifts its top.
static func _cliff(st: SurfaceTool, ends: Array[Vector3], faces: Vector3) -> void:
	for at: Vector2i in [
		Vector2i(0, 1),
		Vector2i(0, 0),
		Vector2i(1, 0),
		Vector2i(0, 1),
		Vector2i(1, 0),
		Vector2i(1, 1)
	]:
		st.set_normal(faces)
		st.set_uv(Vector2(0.0, at.y))
		st.add_vertex(ends[at.x])
