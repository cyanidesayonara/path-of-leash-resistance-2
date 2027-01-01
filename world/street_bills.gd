class_name StreetBills
extends RefCounted
## What people paste up (docs/specs/barri-style.md, Bills): lost dogs, rooms to let with
## strips to tear off, concerts. Rows of them at the foot of the painted end walls, drawn
## with the paint there (WallArt), and a few round a lamppost at nose to eye height.

const SHEET := preload("res://world/textures/bills.webp")  # tools/bills.py
const CELLS := Vector2(4.0, 3.0)
const COUNT := 12
const ON_WALL := Vector2(0.5, 0.7)  # m
const ON_POST := Vector2(0.25, 0.355)  # m
const ROW := 0.56  # m from one to the next along a wall
const MOST := 7  # in a row
const LOW := 1.2  # m up, the middle of the lower row
const MISSING := 0.2  # of them, torn off
const CROOKED := 0.05  # rad
const POST_LOW := 1.15  # m up, the middle of the lowest on a post
const POST_NEXT := 0.4  # m to the one above
const POSTS := Vector2(0.3, 0.6)  # of the posts have some: with no street art, and for all of it
const SIDES := 7  # of the bend round a post
const SEEN := 32.0  # m


## Hangs rows of two bills beside what is sprayed on a wall: along the wall from `from`
## to `to`, where `place` says how one hangs at (along, up).
static func on_wall(key: Array, from: float, to: float, place: Callable) -> Array[int]:
	var what: Array[int] = []
	var many := mini(floori((to - from) / ROW), MOST)
	if many < 2:
		return what
	var one := int(Houses.roll(key, 81) * COUNT) % COUNT
	var other := (one + 1 + int(Houses.roll(key, 82) * (COUNT - 1))) % COUNT
	var start := from + (to - from - many * ROW) * Houses.roll(key, 83)
	for row in 1 + int(Houses.roll(key, 84) * 2.0):
		for k in many:
			var dice := Houses.roll(key + [row, k], 85)
			if dice < MISSING:
				continue
			var up := LOW + row * (ON_WALL.y + 0.05) + (dice - 0.6) * 0.06
			place.call(start + (k + 0.5) * ROW, up, (dice - 0.6) * CROOKED * 2.0)
			what.append(one if (k + row) % 3 != 2 else other)
	return what


static func on_post(
	node: Node3D, s: Solid, style: BarriStyle, cache: Dictionary[String, Material]
) -> void:
	if s.variant != "" or Houses.roll([s.id], 86) > lerpf(POSTS.x, POSTS.y, style.street_art):
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 1 + int(Houses.roll([s.id], 87) * 3.0):
		var what := int(Houses.roll([s.id, k], 88) * COUNT) % COUNT
		var turn := Houses.roll([s.id, k], 89) * TAU
		_round(
			tool, s.radius() + 0.006 + 0.002 * k, turn, POST_LOW + k * POST_NEXT - s.half.y, what
		)
	if not cache.has("_bills"):
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = SHEET
		mat.albedo_color = Color(0.9, 0.88, 0.84)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.roughness = 0.95
		cache["_bills"] = mat
	var mi := MeshInstance3D.new()
	mi.name = "Bills"
	mi.mesh = tool.commit()
	mi.material_override = cache["_bills"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = SEEN
	node.add_child(mi)


## One bill bent round a post of `r`, its middle `y` up and facing `turn`.
static func _round(tool: SurfaceTool, r: float, turn: float, y: float, what: int) -> void:
	var cell := Vector2(what % int(CELLS.x), floorf(what / CELLS.x))
	for k in SIDES:
		var corners: Array[Array] = []
		for u: float in [k / float(SIDES), (k + 1) / float(SIDES)]:
			var a := turn + (u - 0.5) * ON_POST.x / r
			var out := Vector3(sin(a), 0.0, cos(a))
			for v: float in [0.0, 1.0]:
				var at := out * r + Vector3.UP * (y + (0.5 - v) * ON_POST.y)
				corners.append([at, out, (cell + Vector2(u, v)) / CELLS])
		for n: int in [0, 2, 1, 1, 2, 3]:
			var normal: Vector3 = corners[n][1]
			var uv: Vector2 = corners[n][2]
			var at: Vector3 = corners[n][0]
			tool.set_normal(normal)
			tool.set_uv(uv)
			tool.add_vertex(at)
