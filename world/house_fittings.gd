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
## An air conditioner: its case, the dark behind its grille, the fan and bars.
const CASE := Color("#c9c5ba")
const CASE_DARK := Color("#3c4043")
const CASE_BARS := Color("#a19d93")
const FAN := 0.19  # m, its radius
const FAN_SIDES := 12
const BLADES := 4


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
	FacadeDetails.add_box(st, Vector3.UP * SLAB * 0.5 + Vector3.BACK * deep * 0.5, slab)
	var mid := Vector3.UP * (SLAB + PANEL * 0.5)
	var front := Vector3(wide, PANEL, PANEL_T)
	FacadeDetails.add_box(st, mid + Vector3.BACK * (deep - PANEL_T * 0.5), front)
	for s: float in [-1.0, 1.0]:
		var side := Vector3(PANEL_T, PANEL, deep)
		var x := Vector3.RIGHT * s * (wide - PANEL_T) * 0.5
		FacadeDetails.add_box(st, mid + x + Vector3.BACK * deep * 0.5, side)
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


## The box that hums on the wall, its fan toward +z: one surface, painted by
## vertex, as there are hundreds.
static func air_conditioner(size: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(CASE)
	FacadeDetails.add_box(st, Vector3.ZERO, size)
	var face := size.z * 0.5
	var hub := Vector3(-size.x * 0.5 + size.y * 0.5, 0.0, face + 0.004)
	st.set_normal(Vector3.BACK)
	_disc(st, hub, FAN, 0.0, TAU, CASE_DARK)
	for k in BLADES:
		var from := TAU * k / BLADES
		_disc(st, hub + Vector3.BACK * 0.003, FAN * 0.9, from, from + 0.75, CASE_BARS)
	_disc(st, hub + Vector3.BACK * 0.006, FAN * 0.3, 0.0, TAU, CASE)
	st.set_color(CASE_BARS)
	for k in 4:  # the slats beside it
		var at := Vector3(size.x * 0.33, size.y * (0.27 - 0.18 * k), face)
		FacadeDetails.add_box(st, at, Vector3(size.x * 0.24, 0.025, 0.02))
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.6
	mesh.surface_set_material(0, mat)
	return mesh


## A flat round, or a slice of one, facing +z.
static func _disc(st: SurfaceTool, at: Vector3, r: float, a0: float, a1: float, col: Color) -> void:
	var steps := maxi(2, roundi(FAN_SIDES * (a1 - a0) / TAU))
	for k in steps:
		var a := lerpf(a0, a1, float(k) / steps)
		var b := lerpf(a0, a1, float(k + 1) / steps)
		for p: Vector3 in [
			at, at + Vector3(cos(b), sin(b), 0.0) * r, at + Vector3(cos(a), sin(a), 0.0) * r
		]:
			st.set_color(col)
			st.set_normal(Vector3.BACK)
			st.add_vertex(p)
