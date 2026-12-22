class_name Carved
extends RefCounted
## Skins fine enough to carve: SkinMesh's rings, as many sides as asked,
## pushed about by hand and painted after. For the few big faces a camera
## goes close to; a dog's skin is SkinMesh.loft.


## `shape` moves a point, given it and its normal; `paint` colors it, given
## where it ended up and its new normal. Colors are sRGB.
static func skin(
	rings: Array[Vector4], sides: int, smooth: int, shape: Callable, paint: Callable
) -> ArrayMesh:
	var bare := SkinMesh.shell(rings, sides, smooth)
	var points: PackedVector3Array = bare[0]
	var was: PackedVector3Array = bare[1]
	var index: PackedInt32Array = bare[2]
	if shape.is_valid():
		for i in points.size():
			points[i] = shape.call(points[i], was[i])
	var count := (rings.size() - 1) * smooth + 1
	var normals := SkinMesh._normals(points, count, sides)
	var colors := PackedColorArray()
	for i in points.size():
		var col: Color = paint.call(points[i], normals[i])
		colors.append(col)
	return mesh(points, normals, index, colors)


static func mesh(
	points: PackedVector3Array,
	normals: PackedVector3Array,
	index: PackedInt32Array,
	colors: PackedColorArray,
	uv := PackedVector2Array()
) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = index
	arrays[Mesh.ARRAY_COLOR] = colors
	if not uv.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uv
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## How much of a dab at `at`, `wide` in each direction, a point is in: 1 in
## its middle, falling off to nothing.
static func dab(p: Vector3, at: Vector3, wide: Vector3) -> float:
	return exp(-((p - at) / wide).length_squared())


static func one(c: Color) -> Callable:
	return func(_p: Vector3, _n: Vector3) -> Color: return c


## A smooth ball squashed to `size` (its half widths).
static func ball(on: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var round_mesh := SphereMesh.new()
	round_mesh.radius = 1.0
	round_mesh.height = 2.0
	var small := maxf(size.x, maxf(size.y, size.z)) < 0.05
	round_mesh.radial_segments = 12 if small else 24
	round_mesh.rings = 6 if small else 12
	var mi := MeshInstance3D.new()
	mi.mesh = round_mesh
	mi.scale = size
	mi.position = at
	mi.material_override = mat
	if maxf(size.x, maxf(size.y, size.z)) < SkinMesh.CASTS_FROM:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(mi)
	return mi


## A straight limb from `a` to `b`, `ra` thick at one end and `rb` at the
## other, round at both.
static func limb(
	on: Node3D, a: Vector3, b: Vector3, ra: float, rb: float, mat: Material
) -> MeshInstance3D:
	var span := a.distance_to(b)
	var rings: Array[Vector4] = [
		Vector4(-ra, 0.0, 0.0, 0.0),
		Vector4(-ra * 0.7, 0.0, ra * 0.72, ra * 0.72),
		Vector4(0.0, 0.0, ra, ra),
		Vector4(span, 0.0, rb, rb),
		Vector4(span + rb * 0.7, 0.0, rb * 0.72, rb * 0.72),
		Vector4(span + rb, 0.0, 0.0, 0.0),
	]
	var mi := MeshInstance3D.new()
	mi.mesh = skin(rings, 14, 2, Callable(), one(Color.WHITE))
	mi.material_override = mat
	var along := (b - a).normalized()
	var up := Vector3.UP if absf(along.y) < 0.95 else Vector3.RIGHT
	mi.transform = Transform3D(Basis.looking_at(-along, up), a)
	on.add_child(mi)
	return mi


## Joins the plain parts hung straight on `on` into as few meshes as they
## have finishes, their colors painted on. For parts that never move again
## on their own: a hundred buttons are one draw, not a hundred.
static func weld(on: Node3D) -> void:
	var lots: Dictionary[String, Array] = {}
	for child in on.get_children():
		var mi := child as MeshInstance3D
		if mi == null or mi.get_child_count() > 0:
			continue
		var mat := mi.material_override as StandardMaterial3D
		if mat == null or mat.vertex_color_use_as_albedo:
			continue
		var kind := (
			"%.2f %.2f %d %d" % [mat.roughness, mat.metallic, mat.shading_mode, mat.cull_mode]
		)
		if not lots.has(kind):
			lots[kind] = []
		lots[kind].append(mi)
	for kind in lots:
		if lots[kind].size() > 1:
			_weld_lot(on, lots[kind])


static func _weld_lot(on: Node3D, lot: Array) -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	var finish: StandardMaterial3D = null
	for mi: MeshInstance3D in lot:
		var mat: StandardMaterial3D = mi.material_override
		if finish == null:
			finish = mat.duplicate()
			finish.albedo_color = Color.WHITE
			finish.vertex_color_use_as_albedo = true
			finish.vertex_color_is_srgb = true
		var arrays := mi.mesh.surface_get_arrays(0)
		var from := points.size()
		var its_points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var its_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var turned := mi.basis.inverse().transposed()
		for i in its_points.size():
			points.append(mi.transform * its_points[i])
			normals.append((turned * its_normals[i]).normalized())
			colors.append(mat.albedo_color)
		if arrays[Mesh.ARRAY_INDEX] == null:
			for i in its_points.size():
				index.append(from + i)
		else:
			var its_index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for i in its_index:
				index.append(from + i)
		on.remove_child(mi)
		mi.free()
	var out := MeshInstance3D.new()
	out.mesh = mesh(points, normals, index, colors)
	out.material_override = finish
	on.add_child(out)
