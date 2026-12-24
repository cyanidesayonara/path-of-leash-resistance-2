class_name SkinMesh
extends RefCounted
## Smooth skins for living things: lofted through oval rings, colored per
## vertex, with fur where asked (docs/specs/dog-body.md). A ring is
## [z, y, half width, half height] on a path in the y-z plane.

const SIDES := 22
const SMOOTH := 4  # drawn rings between two given ones
const FUR := preload("res://view/shaders/fur.gdshader")
const SHELL_GAP := 0.0027  # m between shells
const SHELLS_MOST := 18
## Farther off, fewer shells and then a coarser skin (Godot picks by how big
## the slip, m, would look): every other shell, every fourth, no fur.
const THIN_SLIP := 0.004
const COARSE_SLIP := 0.01
const BARE_SLIP := 0.035
const CASTS_FROM := 0.03  # m, a ball smaller than this casts no shadow
const SHORTEST := 0.0008  # m, below this it is skin

## Set while something is carved after a dog (CarouselRide): lofts come out
## coarse and without fur.
static var carving := false


## A closed skin through `rings` in the y-z plane. `paint` colors a point
## from its place and normal; `curls` roughs the surface into a fleece.
## `hair` says how long the fur is at a point (m), and `comb` which way it
## lies. A furry skin needs the fur material.
static func loft(
	rings: Array[Vector4],
	paint: Callable,
	curls := 0.0,
	hair := Callable(),
	comb := Vector3(0.0, -0.45, 0.9)
) -> ArrayMesh:
	var points := _surface(rings, curls)
	var count := points.size() / float(SIDES)
	var normals := _normals(points, int(count))
	var colors := PackedColorArray()
	for i in points.size():
		var col: Color = paint.call(points[i], normals[i])
		col.a = 1.0
		colors.append(col)
	var index := PackedInt32Array()
	for i in int(count) - 1:
		for k in SIDES:
			var a := i * SIDES + k
			var b := i * SIDES + (k + 1) % SIDES
			_face(index, points, normals, a, a + SIDES, b)
			_face(index, points, normals, b, a + SIDES, b + SIDES)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var coarse := _coarse(points, normals, int(count))
	if carving:
		return Carved.mesh(points, normals, coarse, colors)
	var lods := {COARSE_SLIP: coarse}
	var skin: Array = []
	if hair.is_valid():
		var bare := index.duplicate()
		skin = [points.duplicate(), normals.duplicate(), bare]
		var tall := PackedFloat32Array()
		var combs := PackedVector3Array()
		combs.resize(points.size())
		combs.fill(comb)
		for i in points.size():
			var span: float = hair.call(points[i], normals[i])
			tall.append(span)
		var layers := _fur(points, normals, colors, index, tall, combs, arrays)
		if layers > 0:
			lods = _thinner(index, bare, coarse, layers)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
	if not skin.is_empty():
		out.set_meta("skin", _skin_only(skin, coarse))
	return out


## Every other point of a skin, for far off.
static func _coarse(
	points: PackedVector3Array, normals: PackedVector3Array, count: int
) -> PackedInt32Array:
	var index := PackedInt32Array()
	for i in range(0, count - 1, 2):
		var on := mini(i + 2, count - 1)
		for k in range(0, SIDES, 2):
			var next := (k + 2) % SIDES
			var a := i * SIDES + k
			var b := i * SIDES + next
			_face(index, points, normals, a, on * SIDES + k, b)
			_face(index, points, normals, b, on * SIDES + k, on * SIDES + next)
	return index


## The furry skin's lesser levels: `index` is the skin and then its shells,
## `layers` of them, the last the tips.
static func _thinner(
	index: PackedInt32Array, skin: PackedInt32Array, coarse: PackedInt32Array, layers: int
) -> Dictionary:
	@warning_ignore("integer_division")
	var each := (index.size() - skin.size()) / layers
	var half := skin.duplicate()
	var few := coarse.duplicate()
	for layer in layers:
		var from := skin.size() + layer * each
		if (layers - 1 - layer) % 2 == 0:
			half.append_array(index.slice(from, from + each))
		if (layers - 1 - layer) % 4 == 0:
			few.append_array(index.slice(from, from + each))
	return {THIN_SLIP: half, COARSE_SLIP: few, BARE_SLIP: coarse}


## The skin under the fur, to cast its shadow.
static func _skin_only(skin: Array, coarse: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = skin[0]
	arrays[Mesh.ARRAY_NORMAL] = skin[1]
	arrays[Mesh.ARRAY_INDEX] = skin[2]
	var out := ArrayMesh.new()
	var full: PackedInt32Array = skin[2]
	var less := {COARSE_SLIP: coarse} if coarse.size() < full.size() else {}
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], less)
	return out


## Hangs `mesh` on `parent`. Fur is kept out of the shadow passes, where it
## would be drawn several times over for nothing, and small balls (an eye, a
## tag) too.
static func part(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	var ball := mesh as SphereMesh
	if ball != null and ball.radius < CASTS_FROM:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif mesh.has_meta("skin"):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var shade := MeshInstance3D.new()
		shade.name = "Shade"
		shade.mesh = mesh.get_meta("skin")
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		mi.add_child(shade)
	return mi


## A plain skin's [points, normals, index], as fine as asked: for a crowd
## that is one mesh drawn many times.
static func shell(rings: Array[Vector4], sides: int, smooth: int) -> Array:
	var points := _surface(rings, 0.0, sides, smooth)
	var count := (rings.size() - 1) * smooth + 1
	var normals := _normals(points, count, sides)
	var index := PackedInt32Array()
	for i in count - 1:
		for k in sides:
			var a := i * sides + k
			var b := i * sides + (k + 1) % sides
			_face(index, points, normals, a, a + sides, b)
			_face(index, points, normals, b, a + sides, b + sides)
	return [points, normals, index]


## The skin's points: `sides` round each of the smoothed rings.
static func _surface(
	rings: Array[Vector4], curls: float, sides := SIDES, smooth := SMOOTH
) -> PackedVector3Array:
	var fine: Array[Vector4] = []
	for i in rings.size() - 1:
		var before := rings[maxi(i - 1, 0)]
		var after := rings[mini(i + 2, rings.size() - 1)]
		for k in smooth:
			var r := rings[i].cubic_interpolate(rings[i + 1], before, after, float(k) / smooth)
			fine.append(Vector4(r.x, r.y, maxf(r.z, 0.002), maxf(r.w, 0.002)))
	fine.append(rings[rings.size() - 1])
	for end: int in [0, fine.size() - 1]:  # a pointed end is closed, not a pinhole
		if maxf(fine[end].z, fine[end].w) < 0.006:
			fine[end] = Vector4(fine[end].x, fine[end].y, 0.0002, 0.0002)
	var points := PackedVector3Array()
	for i in fine.size():
		var next := fine[mini(i + 1, fine.size() - 1)]
		var last := fine[maxi(i - 1, 0)]
		var along := Vector3(0.0, next.y - last.y, next.x - last.x).normalized()
		var up := along.cross(Vector3.RIGHT)
		var c := Vector3(0.0, fine[i].y, fine[i].x)
		for k in sides:
			var a := TAU * k / sides
			var out := Vector3.RIGHT * cos(a) * fine[i].z + up * sin(a) * fine[i].w
			if curls > 0.0 and fine[i].z > 0.02:
				out += out.normalized() * curls * sin(k * 2.1 + i * 1.3) * cos(k * 1.3 - i * 2.4)
			points.append(c + out)
	return points


## Outward normals. Which way round is out is asked of the whole skin: on a
## blunt end a ring's own middle cannot say.
static func _normals(points: PackedVector3Array, count: int, sides := SIDES) -> PackedVector3Array:
	var normals := PackedVector3Array()
	var out := 0.0
	for i in count:
		var middle := Vector3.ZERO
		for k in sides:
			middle += points[i * sides + k] / sides
		for k in sides:
			var p := points[i * sides + k]
			var round_a := points[i * sides + (k + 1) % sides]
			var round_b := points[i * sides + (k + sides - 1) % sides]
			var on := points[mini(i + 1, count - 1) * sides + k]
			var back := points[maxi(i - 1, 0) * sides + k]
			var n := (round_a - round_b).cross(on - back)
			if n.length_squared() > 1e-14:
				n = n.normalized()
				out += n.dot(p - middle)
			normals.append(n)
	for i in normals.size():
		if normals[i].length_squared() < 0.5:  # a pinched point takes its neighbor's
			var near := i + sides if i < sides else i - sides
			normals[i] = normals[near]
		elif out < 0.0:
			normals[i] = -normals[i]
	return normals


## Adds a triangle wound to face its normals (Godot's fronts are clockwise).
static func _face(
	index: PackedInt32Array,
	points: PackedVector3Array,
	normals: PackedVector3Array,
	a: int,
	b: int,
	c: int
) -> void:
	var face := (points[b] - points[a]).cross(points[c] - points[a])
	var front := face.dot(normals[a] + normals[b] + normals[c]) <= 0.0
	index.append_array([a, b, c] if front else [a, c, b])


## Lays shells over the skin, each a little further out along the hair and
## bent the way it is combed, for the fur shader to cut into strands. More
## of them the longer the hair, none where there is none. Says how many.
static func _fur(
	points: PackedVector3Array,
	normals: PackedVector3Array,
	colors: PackedColorArray,
	index: PackedInt32Array,
	tall: PackedFloat32Array,
	combs: PackedVector3Array,
	arrays: Array
) -> int:
	var skin := points.size()
	var faces := index.size()
	var most := 0.0
	for i in skin:
		tall[i] = tall[i] if tall[i] > SHORTEST else 0.0
		most = maxf(most, tall[i])
	var shells := clampi(ceili(most / SHELL_GAP), 3, SHELLS_MOST) if most > 0.0 else 0
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for layer in shells + 1:
		var out := float(layer) / maxi(shells, 1)
		for i in skin:
			var p := points[i]
			uv.append(Vector2(p.x, p.y))
			uv2.append(Vector2(p.z, tall[i]))
			if layer == 0:
				continue
			var n := normals[i]
			var comb := combs[i]
			var lie := (comb - n * comb.dot(n)) * 0.9
			points.append(p + (n * out * 0.8 + lie * out * sqrt(out)) * tall[i])
			normals.append((n + lie * 0.25 * out).normalized())
			colors.append(Color(colors[i], 1.0 - out))
		if layer == 0:
			continue
		for f in range(0, faces, 3):
			if tall[index[f]] + tall[index[f + 1]] + tall[index[f + 2]] > 0.0:
				for v in 3:
					index.append(index[f + v] + layer * skin)
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	return shells


## Fur on a sculpt (tools/sculpt/cat.py): its UV.x says how long the hair is
## at a point (m), UV.y and UV2 which way it lies: y, then x and z.
static func fleece(sculpt: Mesh) -> ArrayMesh:
	var arrays := sculpt.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var tall := PackedFloat32Array()
	var combs := PackedVector3Array()
	for i in points.size():
		tall.append(uv[i].x)
		combs.append(Vector3(uv2[i].x, uv[i].y, uv2[i].y))
	var bare := index.duplicate()
	var skin := [points.duplicate(), normals.duplicate(), bare]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var layers := _fur(points, normals, colors, index, tall, combs, out)
	out[Mesh.ARRAY_VERTEX] = points
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_COLOR] = colors
	out[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	var lods := _thinner(index, bare, bare, layers) if layers > 0 else {}
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], lods)
	mesh.set_meta("skin", _skin_only(skin, bare))
	return mesh


## The material of a skin with fur on it, its colors painted.
static func fur_material(rim: bool, pepper := 0.12) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FUR
	m.set_shader_parameter("pepper", pepper)
	m.set_shader_parameter("rim", 0.3 if rim else 0.0)
	return m


## The material a skin is drawn with. `rim` keeps a dark coat's outline
## against dark ground.
static func material(rim: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.62
	m.rim_enabled = rim
	m.rim = 0.35
	m.rim_tint = 0.6
	return m


static func flat(col: Color, rough := 0.7) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m
