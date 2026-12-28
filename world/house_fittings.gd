class_name HouseFittings
extends RefCounted
## What the houses of a row hang out that whole boxes do not
## (docs/specs/barri-style.md, Houses): balconies walled in below the rail, as
## the blocks of the sixties have them, and awnings pulled out over them.

const WALLED := 0.62  # of the houses in a barri of solid balconies
const PANEL := 0.86  # m
const PANEL_T := 0.09
const SLAB := 0.14
const AWNING_TOP := 2.2  # m over the balcony's floor
const AWNING_DROP := 0.95
const AWNING_OUT := 0.45  # m past the balcony
const VALANCE := 0.22
const CREAM := Color("#e6dcc6")


static func width(style: BarriStyle) -> float:
	return style.bay_width * 0.88


## One balcony of a house, railed or walled, with or without its awning.
static func place(
	at: FacadeDetails.Placed,
	style: BarriStyle,
	f: FacadeDetails.Front,
	spot: Transform3D,
	key: Array
) -> void:
	var h := style.houses
	if h == null:
		at.balconies.append(spot)
		return
	var own := [key[0], f.house.number]
	var kind := f.house.kind
	var stand := spot
	spot = (
		spot * Transform3D(Basis.from_scale(Vector3(kind.reach.x, 1.0, kind.reach.y)), Vector3.ZERO)
	)
	if kind.balcony == "solid" and Houses.roll(own, 21) < WALLED:
		at.solids.append(spot)
		at.solid_cols.append(CREAM.lerp(style.walls[f.house.wall], Houses.roll(own, 22)))
	else:
		at.balconies.append(spot)
	if Houses.roll(key, 23) < kind.awnings:
		at.awnings.append(stand)
		# a house agrees on a colour, all but the odd one
		var pick := own if Houses.roll(key, 24) < 0.8 else key
		var c := int(Houses.roll(pick, 25) * h.awning_colors.size()) % h.awning_colors.size()
		at.awning_cols.append(h.awning_colors[c])


## The wall at local z 0, the street toward +z, tinted by its instance.
static func parapet(style: BarriStyle) -> ArrayMesh:
	var wide := width(style)
	var deep := style.balcony_depth
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slab := Vector3(wide, SLAB, deep)
	FacadeDetails._box(st, Vector3.UP * SLAB * 0.5 + Vector3.BACK * deep * 0.5, slab)
	var mid := Vector3.UP * (SLAB + PANEL * 0.5)
	var front := Vector3(wide, PANEL, PANEL_T)
	FacadeDetails._box(st, mid + Vector3.BACK * (deep - PANEL_T * 0.5), front)
	for s: float in [-1.0, 1.0]:
		var side := Vector3(PANEL_T, PANEL, deep)
		var x := Vector3.RIGHT * s * (wide - PANEL_T) * 0.5
		FacadeDetails._box(st, mid + x + Vector3.BACK * deep * 0.5, side)
	var mesh := st.commit()
	var mat := FacadeDetails._mat(Color.WHITE, 0.85, true)
	mat.vertex_color_is_srgb = true  # or the desktop washes the tint out
	mesh.surface_set_material(0, mat)
	return mesh


static func awning(style: BarriStyle) -> ArrayMesh:
	var half := width(style) * 0.5
	var out := style.balcony_depth + AWNING_OUT
	var low := AWNING_TOP - AWNING_DROP
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tops: Array[Vector3] = [
		Vector3(-half, AWNING_TOP, 0.0),
		Vector3(half, AWNING_TOP, 0.0),
		Vector3(half, low, out),
		Vector3(-half, low, out),
	]
	var drops: Array[Vector3] = [
		tops[3], tops[2], tops[2] + Vector3.DOWN * VALANCE, tops[3] + Vector3.DOWN * VALANCE
	]
	for q: Array[Vector3] in [tops, drops]:
		var n := (q[2] - q[0]).cross(q[1] - q[0]).normalized()
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.add_vertex(q[i])
	var mesh := st.commit()
	var mat := FacadeDetails._mat(Color.WHITE, 0.9, true)
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, mat)
	return mesh
