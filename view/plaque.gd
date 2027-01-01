class_name Plaque
extends RefCounted
## A nameplate: a thick board with round corners, a thin line let into it and
## capitals raised off it. The barri's own in the zoomed-out view (BarriSign) is
## one, and so are its streets' and squares' (PlaceLabels). Everything is
## measured in capitals of the name.

const FACE := "res://world/fonts/BarriLetters.ttf"  # its bold, each outline in one piece
const PX := 96  # the size the letters are cut at
const CAP := 0.7  # a capital's height, of the face's size
const TRACK := 0.13  # of a capital, between letters
const THICK := 0.3  # the board
const ROUND := 0.3  # its corners
const BEVEL := 0.05
const LINE := Vector2(0.17, 0.045)  # in from the edge, and wide
const STEPS := 6  # to a round corner
const SMALL := 0.5  # the line over the name, "Plaça de la"
const BETWEEN := 0.42  # from it to the name
const EDGE := Vector2(0.75, 0.6)  # board past the letters
const RAISED := 0.07  # the letters off it
const STRIP := Vector2(0.6, 0.4)  # board past the letters of a name in one line
const APART := 0.45  # from "Carrer de" to the name, in one line
const WHAT: Array[String] = ["plaça", "carrer", "travessera", "passeig", "rambla", "passatge"]
const LINKS: Array[String] = ["de", "del", "dels", "la", "les"]


## A name on its board: what it measures, its foot in the middle at the origin.
class Named:
	var mesh: ArrayMesh  # surfaces: the board, the letters and line
	var size := Vector2.ZERO  # m
	var middle := 0.0  # m up, the middle of the name's own line
	var wide := 0.0  # m, the name's own line


## "Plaça de la Vila de Gràcia" as what it is and what it is called, in capitals.
static func split(label: String) -> PackedStringArray:
	var words := label.split(" ", false)
	if words.size() < 2:
		return ["", label.to_upper()]
	var next := words[1].to_lower()
	var of := next in LINKS or next.begins_with("d'")  # "Font de la", "Temple d'"
	if not of and words[0].to_lower() not in WHAT:
		return ["", label.to_upper()]
	var n := 1
	while n < words.size() - 1 and words[n].to_lower() in LINKS:
		n += 1
	return [" ".join(words.slice(0, n)).to_upper(), " ".join(words.slice(n)).to_upper()]


## `label` on a board, its name in capitals `cap` m tall.
static func named(label: String, cap: float, paint: Material, enamel: Material) -> Named:
	var out := Named.new()
	var said := split(label)
	var small := text(said[0], cap * SMALL, cap * RAISED) if said[0] != "" else null
	var big := text(said[1], cap, cap * RAISED)
	var over := cap * (SMALL + BETWEEN) if small != null else 0.0
	out.wide = big.get_aabb().size.x
	var widest := out.wide if small == null else maxf(out.wide, small.get_aabb().size.x)
	out.size = Vector2(widest + cap * EDGE.x * 2.0, cap * (1.0 + EDGE.y * 2.0) + over)
	out.middle = cap * (EDGE.y + 0.5)
	out.mesh = board(out.size, cap)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_line(st, out.size, cap)
	st.generate_normals()
	st.append_from(big, 0, _centered(big, cap * EDGE.y))
	if small != null:
		st.append_from(small, 0, _centered(small, cap * (EDGE.y + 1.0 + BETWEEN)))
	out.mesh = st.commit(out.mesh)
	out.mesh.surface_set_material(0, paint)
	out.mesh.surface_set_material(1, enamel)
	return out


## `label` in one line on a strip, for a wall with little room, small capitals and
## then the name, on one foot.
static func strip(label: String, cap: float, paint: Material, enamel: Material) -> Named:
	var out := Named.new()
	var said := split(label)
	var big := text(said[1], cap, cap * RAISED)
	var small := text(said[0], cap * SMALL, cap * RAISED) if said[0] != "" else null
	var before := small.get_aabb().size.x + cap * APART if small != null else 0.0
	out.wide = big.get_aabb().size.x
	out.size = Vector2(before + out.wide, cap) + cap * STRIP * 2.0
	out.middle = out.size.y * 0.5
	out.mesh = board(out.size, cap)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(_fronts(big), 0, _centered(big, cap * STRIP.y, before * 0.5))
	if small != null:
		var left := -(out.wide + cap * APART) * 0.5
		st.append_from(_fronts(small), 0, _centered(small, cap * STRIP.y, left))
	out.mesh = st.commit(out.mesh)
	out.mesh.surface_set_material(0, paint)
	out.mesh.surface_set_material(1, enamel)
	return out


## The faces alone of a line of letters: on a wall nobody sees the rest, but for a
## camera looking out through a house that has faded, and it read them mirrored.
static func _fronts(mesh: TextMesh) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var nor: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var order: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for k in range(0, order.size(), 3):
		if nor[order[k]].z > 0.5:
			kept.append_array(order.slice(k, k + 3))
	a[Mesh.ARRAY_INDEX] = kept
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


## Letters and nothing else, lying on the ground to be read from the south, in the
## middle at the origin: what is set into a square's paving.
static func laid(label: String, cap: float) -> ArrayMesh:
	var said := split(label)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flat := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
	var big := text(said[1], cap, cap * 0.01)
	var foot := -cap * 0.5
	if said[0] != "":
		var small := text(said[0], cap * SMALL, cap * 0.01)
		foot = -cap * (1.0 + SMALL + BETWEEN) * 0.5
		st.append_from(small, 0, flat * _centered(small, foot + cap * (1.0 + BETWEEN)))
	st.append_from(big, 0, flat * _centered(big, foot))
	return st.commit()


## A line of capitals, half its depth behind z 0.
static func text(said: String, cap: float, off: float) -> TextMesh:
	var face := FontVariation.new()
	face.base_font = load(FACE)
	face.spacing_glyph = roundi(PX * CAP * TRACK)
	var cut := TextMesh.new()
	cut.text = said
	cut.font = face
	cut.font_size = PX
	cut.pixel_size = cap / (PX * CAP)
	cut.depth = off * 2.0
	cut.curve_step = 2.0
	return cut


## Moved so that a capital's foot is at `foot` and its middle at `x`.
static func _centered(mesh: TextMesh, foot: float, x := 0.0) -> Transform3D:
	var up := foot - _baseline(mesh)
	return Transform3D(Basis.IDENTITY, Vector3(x - mesh.get_aabb().get_center().x, up, 0.0))


## Where a line's letters stand, whatever hangs below or stands above them (a
## cedilla, an accent).
static func _baseline(mesh: TextMesh) -> float:
	var plain := mesh.duplicate() as TextMesh
	plain.text = "H"
	return plain.get_aabb().position.y


## The board, its face at z 0 and its foot at y 0.
static func board(size: Vector2, cap: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var bevel := cap * BEVEL
	var side := outline(size, cap, 0.0, -bevel)
	_band(st, outline(size, cap, 0.0, -cap * THICK), side)
	_band(st, side, outline(size, cap, bevel, 0.0))
	var front := outline(size, cap, bevel, 0.0)
	for i in front.size():
		_corner(st, front[i], front[(i + 1) % front.size()], Vector3(0.0, size.y * 0.5, 0.0))
	st.generate_normals()
	return st.commit()


## The thin line round its edge, a mesh of its own.
static func line(size: Vector2, cap: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_line(st, size, cap)
	st.generate_normals()
	return st.commit()


static func _line(st: SurfaceTool, size: Vector2, cap: float) -> void:
	st.set_smooth_group(-1)
	var off := cap * 0.012  # m proud of the board, or the two would flicker
	_band(
		st, outline(size, cap, cap * LINE.x, off), outline(size, cap, cap * (LINE.x + LINE.y), off)
	)


## Round the board, `inset` m in from its edge, counterclockwise from the front.
static func outline(size: Vector2, cap: float, inset: float, z: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var r := maxf(cap * ROUND - inset, 0.01)
	var mid := size * 0.5 - Vector2.ONE * (inset + r)
	for k in 4:
		var quarter := k * PI * 0.5
		var turn := Vector2.RIGHT.rotated(quarter + PI * 0.25).sign()
		for i in STEPS + 1:
			var dir := Vector2.RIGHT.rotated(quarter + PI * 0.5 * i / STEPS)
			var p := turn * mid + dir * r
			out.append(Vector3(p.x, p.y + size.y * 0.5, z))
	return out


static func _band(st: SurfaceTool, outer: PackedVector3Array, inner: PackedVector3Array) -> void:
	for i in outer.size():
		var j := (i + 1) % outer.size()
		_corner(st, outer[i], outer[j], inner[j])
		_corner(st, outer[i], inner[j], inner[i])


## One triangle, given counterclockwise as it is seen.
static func _corner(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for v: Vector3 in [a, c, b]:
		st.add_vertex(v)


static func painted(color: Color, rough := 0.9) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = rough
	paint.metallic_specular = 0.2  # a shine would wash the color out
	return paint
