extends SceneTree
## Draws boot_splash.png: what is on screen while the game loads, in place of
## the engine's own logo. A small 3D set built here and photographed once:
## Millie on a Gracia pavement and the series logo in chunky letters, with the
## sequel's 2 (docs/SERIES.md in the first game's repo has the rules).
##
##   godot --rendering-method gl_compatibility --path . --script res://tools/make_splash.gd \
##       -- --font=../path-of-leash-resistance/fonts/Inter.ttf [--out=PATH]
##
## The font is the series' own, read from the first game's checkout. Run it,
## never hand-edit the picture. SKY is project.godot's boot_splash/bg_color,
## for a window of another shape.

const OUT := "res://boot_splash.png"
const SIZE := Vector2i(1280, 720)
const SUPERSAMPLE := 2
const SKY := Color("#fbdfa0")
const SKY_LIT := Color("#fff0c4")
const RED := Color("#bd4733")
const INK := Color("#452617")
const CREAM := Color("#fff7e0")
const DROP := Color("#734024")
const FUR := Color("#242124")
const FUR_LIT := Color("#39353b")
const FACE := Color("#5d5955")
const GRIZZLE := Color("#8a8580")
const BEARD := Color("#b98a5c")
const EYE := Color("#7a4a22")
const EAR := Color("#171518")
const MUZZLE := Color("#9e9994")
const COLLAR := Color("#b82924")
const SAFFRON := Color("#ffb020")
const WALLS: Array[Color] = [
	Color("#d9b27e"), Color("#c98861"), Color("#dcc59a"), Color("#bd7257"), Color("#d3a267")
]
const SHUTTER := Color("#5c8f73")
const PAVING := Color("#d8c6a4")
const SEAM := Color("#c2ad88")
const LETTER_DEPTH := 0.24
## The font's capitals as a share of its size.
const CAP_HEIGHT := 0.727
## How much heavier than the font's own each stroke is, on each side.
const STROKE := 0.045
const FACE_LIGHT := 0.24

var _set := Node3D.new()
var _font: Font


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OUT
	var font_path := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--font="):
			font_path = arg.trim_prefix("--font=")
		elif arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	var file := FontFile.new()
	if font_path.is_empty() or file.load_dynamic_font(font_path) != OK:
		printerr("splash: name the series font with --font=PATH")
		quit(1)
		return
	_font = file
	var port := SubViewport.new()
	port.size = SIZE * SUPERSAMPLE
	port.msaa_3d = Viewport.MSAA_4X
	port.own_world_3d = true
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(port)
	port.add_child(_set)
	_light()
	_street()
	_millie(Vector3(-3.1, 0.0, 0.0))
	_logo(Vector3(2.72, 3.12, 0.0))
	for i: int in 6:
		await process_frame
	var img := port.get_texture().get_image()
	img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	img.convert(Image.FORMAT_RGB8)
	var err := img.save_png(out)
	print("splash: ", "OK" if err == OK else "FAILED")
	quit(0 if err == OK else 1)


func _light() -> void:
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0.0, 2.9, 13.2)
	_set.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0.0, 2.35, 0.0))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d9d3ea")
	env.ambient_light_energy = 0.42
	var holder := WorldEnvironment.new()
	holder.environment = env
	_set.add_child(holder)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#fff0d2")
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	sun.shadow_blur = 2.4
	sun.directional_shadow_max_distance = 40.0
	sun.rotation_degrees = Vector3(-42.0, -34.0, 0.0)
	_set.add_child(sun)


func _paint(col: Color, rough := 0.75) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


func _put(
	mesh: Mesh, col: Color, at: Vector3, size := Vector3.ONE, turn := Vector3.ZERO
) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _paint(col)
	node.position = at
	node.rotation_degrees = turn
	node.scale = size
	_set.add_child(node)
	return node


## An ellipsoid of these half-sizes.
func _blob(col: Color, at: Vector3, half: Vector3, turn := Vector3.ZERO) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 64
	ball.rings = 32
	return _put(ball, col, at, half, turn)


func _box(col: Color, at: Vector3, size: Vector3) -> void:
	_put(BoxMesh.new(), col, at, size)


## A tube through these points. The leash throws no shadow: it would fall on
## the logo.
func _cord(col: Color, points: Array[Vector3], radius: float, shade := true) -> void:
	for i: int in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var rod := CapsuleMesh.new()
		rod.radius = radius
		rod.height = a.distance_to(b) + radius * 2.0
		var node := _put(rod, col, (a + b) * 0.5)
		if not shade:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var up := (b - a).normalized()
		var side := up.cross(Vector3.BACK).normalized()
		node.basis = Basis(side, up, side.cross(up))


func _street() -> void:
	_box(PAVING, Vector3(0.0, -0.5, -4.0), Vector3(60.0, 1.0, 30.0))
	for i: int in 31:
		_box(SEAM, Vector3(float(i) - 15.0, 0.002, -4.0), Vector3(0.035, 0.01, 22.0))
	for i: int in 16:
		_box(SEAM, Vector3(0.0, 0.002, 5.0 - float(i)), Vector3(40.0, 0.01, 0.035))
	# a low row of houses across the square, no two the same height
	var heights: Array[float] = [2.7, 2.1, 2.5, 1.9, 2.3, 1.8, 2.2, 1.9, 2.4, 2.0, 2.6]
	for i: int in heights.size():
		var x := (float(i) - 5.0) * 2.5
		var tall := heights[i]
		_box(WALLS[i % WALLS.size()], Vector3(x, tall * 0.5, -9.5), Vector3(2.46, tall, 2.0))
		_box(CREAM, Vector3(x, tall + 0.04, -9.4), Vector3(2.56, 0.12, 2.1))
		for column: int in 3:
			var wx := x + (float(column) - 1.0) * 0.72
			_box(INK.lightened(0.15), Vector3(wx, 0.38, -8.49), Vector3(0.46, 0.76, 0.02))
			for storey: int in 2:
				var wy := 1.22 + float(storey) * 0.72
				if wy + 0.3 < tall:
					_box(SHUTTER, Vector3(wx, wy, -8.48), Vector3(0.32, 0.46, 0.04))
					_box(INK, Vector3(wx, wy - 0.25, -8.42), Vector3(0.46, 0.04, 0.12))
	for x: float in [-7.3, 6.6]:
		_put(CylinderMesh.new(), DROP, Vector3(x, 0.7, -5.5), Vector3(0.16, 0.7, 0.16))
		_blob(Color("#7fae55"), Vector3(x, 1.75, -5.5), Vector3(0.95, 0.82, 0.95))
		_blob(Color("#8fbf5f"), Vector3(x - 0.35, 2.1, -5.3), Vector3(0.6, 0.5, 0.6))


## Sitting, seen from the front, looking up along the leash.
func _millie(at: Vector3) -> void:
	# haunches, body, chest
	for s: float in [-1.0, 1.0]:
		_blob(FUR, at + Vector3(s * 0.95, 0.55, -0.5), Vector3(0.62, 0.62, 0.95))
		_blob(FUR_LIT, at + Vector3(s * 1.05, 0.16, 0.35), Vector3(0.3, 0.18, 0.5))
	_blob(FUR, at + Vector3(0.0, 1.25, -0.25), Vector3(1.02, 1.4, 0.9))
	_blob(CREAM, at + Vector3(0.0, 1.42, 0.5), Vector3(0.36, 0.5, 0.2), Vector3(-14.0, 0.0, 0.0))
	for i: int in 13:
		var a := lerpf(-2.0, 2.0, float(i) / 12.0)
		var edge := at + Vector3(sin(a) * 0.32, 1.42 - cos(a) * 0.42, 0.55)
		_tuft(CREAM, edge, Vector3(sin(a) * 0.6, -1.0, 0.12), 0.26 + 0.12 * float(i % 2), 0.1)
	for s: float in [-1.0, 1.0]:
		var leg := CapsuleMesh.new()
		leg.radius = 0.25
		leg.height = 1.5
		_put(leg, FUR, at + Vector3(s * 0.46, 0.75, 0.42), Vector3.ONE, Vector3(0.0, 0.0, s * -3.0))
		_blob(FUR_LIT, at + Vector3(s * 0.48, 0.17, 0.62), Vector3(0.31, 0.2, 0.42))
		for toe: float in [-1.0, 0.0, 1.0]:
			_blob(CREAM, at + Vector3(s * 0.48 + toe * 0.17, 0.12, 0.96), Vector3(0.1, 0.11, 0.12))
	# the collar and its tag
	var ring := TorusMesh.new()
	ring.inner_radius = 0.62
	ring.outer_radius = 0.92
	ring.rings = 64
	ring.ring_segments = 24
	_put(
		ring,
		COLLAR,
		at + Vector3(0.0, 2.18, 0.02),
		Vector3(1.06, 1.25, 0.98),
		Vector3(9.0, 0.0, 0.0)
	)
	var tag := CylinderMesh.new()
	_put(
		tag,
		SAFFRON,
		at + Vector3(-0.12, 1.78, 0.93),
		Vector3(0.38, 0.03, 0.38),
		Vector3(78.0, 0.0, 6.0)
	)
	# the leash, off to whoever is holding it
	var line: Array[Vector3] = []
	var clip := at + Vector3(0.72, 2.12, 0.62)
	var hand := at + Vector3(4.0, 7.4, 1.4)
	for i: int in 13:
		var t := float(i) / 12.0
		line.append(clip.lerp(hand, t) + Vector3(0.12, -0.16, 0.0) * sin(t * PI))
	_cord(SAFFRON, line, 0.105, false)
	_blob(CREAM, clip, Vector3(0.17, 0.17, 0.17))
	# the head
	var h := at + Vector3(0.0, 3.3, 0.28)
	_blob(FACE, h, Vector3(1.2, 1.08, 1.02))
	_wire(h)
	# ears set high, never doing the same thing: one flies out, one folds over
	_blob(EAR, h + Vector3(-1.0, 0.86, -0.05), Vector3(0.52, 0.32, 0.3), Vector3(0.0, 0.0, -12.0))
	_blob(EAR, h + Vector3(-1.62, 0.76, 0.05), Vector3(0.62, 0.34, 0.2), Vector3(0.0, 12.0, 24.0))
	_blob(EAR, h + Vector3(0.88, 0.82, -0.05), Vector3(0.5, 0.33, 0.34), Vector3(0.0, 0.0, -24.0))
	_blob(EAR, h + Vector3(1.27, 0.32, 0.12), Vector3(0.34, 0.68, 0.2), Vector3(-8.0, 18.0, 13.0))
	# the muzzle, the nose and a crooked smile
	_blob(MUZZLE.darkened(0.28), h + Vector3(0.0, -0.36, 0.62), Vector3(0.76, 0.6, 0.55))
	_blob(MUZZLE, h + Vector3(0.0, -0.42, 0.84), Vector3(0.62, 0.45, 0.52))
	_blob(MUZZLE, h + Vector3(0.0, 0.0, 0.86), Vector3(0.24, 0.38, 0.3))
	var nose := _blob(EAR, h + Vector3(0.0, -0.18, 1.32), Vector3(0.27, 0.18, 0.16))
	nose.material_override = _paint(EAR, 0.2)
	var smile: Array[Vector3] = []
	for i: int in 9:
		var a := lerpf(-1.0, 1.0, float(i) / 8.0)
		smile.append(
			h + Vector3(a * 0.34, -0.64 + absf(a) * absf(a) * 0.14 + a * 0.05, 1.31 - a * a * 0.12)
		)
	_cord(EAR, smile, 0.028)
	_cord(EAR, [h + Vector3(0.0, -0.32, 1.37), h + Vector3(0.0, -0.62, 1.33)], 0.024)
	for s: float in [-1.0, 1.0]:
		for f: Vector2 in [Vector2(0.34, -0.3), Vector2(0.45, -0.42), Vector2(0.3, -0.47)]:
			var q := Vector2(f.x / 0.62, (f.y + 0.42) / 0.45)
			var out := 0.84 + 0.52 * sqrt(1.0 - q.length_squared())
			_blob(INK, h + Vector3(s * f.x, f.y, out), Vector3(0.034, 0.034, 0.02))
	# big round eyes up at the hand on the leash, and grizzled brows
	for s: float in [-1.0, 1.0]:
		var e := h + Vector3(s * 0.47, 0.28, 0.78)
		_blob(EAR, e + Vector3(0.0, 0.0, -0.05), Vector3(0.4, 0.4, 0.27))
		_blob(Color.WHITE, e, Vector3(0.36, 0.36, 0.28))
		_blob(EYE, e + Vector3(0.1, 0.09, 0.17), Vector3(0.225, 0.225, 0.12))
		_blob(EAR, e + Vector3(0.115, 0.105, 0.215), Vector3(0.145, 0.145, 0.1))
		var glint := _blob(Color.WHITE, e + Vector3(0.04, 0.17, 0.31), Vector3(0.065, 0.065, 0.04))
		var bright := _paint(Color.WHITE)
		bright.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glint.material_override = bright
		_blob(
			MUZZLE,
			h + Vector3(s * 0.5, 0.78, 0.72),
			Vector3(0.25, 0.1, 0.14),
			Vector3(-30.0, 0.0, s * -14.0 + 8.0)
		)


## A lock of wiry fur from `base`, pointing `way`.
func _tuft(col: Color, base: Vector3, way: Vector3, long: float, thick: float) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = thick
	cone.height = long
	var up := way.normalized()
	var node := _put(cone, col, base + up * long * 0.4)
	var side := up.cross(Vector3(0.0, 0.31, 0.95)).normalized()
	node.basis = Basis(side, up, side.cross(up))


## The scruff round her head: silver on the crown, wiry cheeks, a tan beard.
func _wire(h: Vector3) -> void:
	for i: int in 17:
		var a := lerpf(-0.62, 0.62, float(i) / 16.0)
		for row: int in 3:
			var back := 0.45 - float(row) * 0.42
			var out := Vector3(sin(a) * 1.1, cos(a), back)
			var base := h + Vector3(out.x * 1.05, out.y * 0.98, back * 0.8)
			var lean := Vector3(sin(float(i * 5 + row * 3)) * 0.35, 0.0, 0.25)
			var long := 0.3 + 0.1 * sin(float(i * 7 + row))
			_tuft(GRIZZLE if (i + row) % 3 != 0 else MUZZLE, base, out + lean, long, 0.075)
	for s: float in [-1.0, 1.0]:
		for i: int in 7:
			var a := lerpf(1.75, 2.6, float(i) / 6.0)
			var out := Vector3(sin(a) * s, cos(a), 0.12)
			var base := h + Vector3(out.x * 1.08, out.y * 0.98, 0.22)
			_tuft(GRIZZLE if i % 2 == 0 else FACE, base, out + Vector3(0.0, -0.3, 0.1), 0.4, 0.11)
	for row: int in 2:
		for i: int in 11:
			var a := lerpf(-1.15, 1.15, float(i) / 10.0)
			var base := h + Vector3(sin(a) * 0.62, -0.46 - cos(a) * 0.36, 0.78 - float(row) * 0.22)
			var way := Vector3(sin(a) * 0.9, -cos(a) - 0.2, 0.32)
			_tuft(BEARD if (i + row) % 2 == 0 else GRIZZLE, base, way, 0.36, 0.105)


func _logo(at: Vector3) -> void:
	var board := Node3D.new()
	_set.add_child(board)
	board.position = at
	board.rotation_degrees = Vector3(-3.0, -9.0, 2.4)
	_word(board, "PATH OF", Vector2(0.0, 1.47), 0.56, 0.26, INK)
	_word(board, "LEASH", Vector2(0.0, 0.2), 1.3, 0.14, RED)
	_word(board, "RESISTANCE", Vector2(0.0, -1.0), 0.66, 0.085, INK)
	_word(board, "2", Vector2(0.0, -2.42), 1.5, 0.0, RED)


## A line of letters centred on `mid`, `tall` high: the face, a cream rim
## round it, and the warm brown drop behind.
func _word(board: Node3D, text: String, mid: Vector2, tall: float, gap: float, col: Color) -> void:
	var letters: Array[Array] = []
	var wide := 0.0
	for c: String in text:
		var shape: Array[PackedVector2Array] = []
		if c != " ":
			shape = _grown(_letter(c, tall), tall * STROKE)
		letters.append(shape)
		wide += _bounds(shape, tall).size.x + gap
	var rim := 0.05 + tall * 0.035
	var x := mid.x - (wide - gap) * 0.5
	for shape: Array[PackedVector2Array] in letters:
		var box := _bounds(shape, tall)
		if not shape.is_empty():
			var at := Vector3(x - box.position.x, mid.y - tall * 0.5, 0.0)
			var edge := _grown(shape, rim)
			_extrude(board, shape, col, at + Vector3(0.0, 0.0, 0.07), LETTER_DEPTH)
			_extrude(board, edge, CREAM, at, LETTER_DEPTH)
			var under := at + Vector3(0.02, -0.05 - tall * 0.04, -LETTER_DEPTH)
			_extrude(board, edge, DROP, under, LETTER_DEPTH)
		x += box.size.x + gap


func _bounds(shape: Array[PackedVector2Array], tall: float) -> Rect2:
	if shape.is_empty():
		return Rect2(0.0, 0.0, tall * 0.42, tall)
	var box := Rect2(shape[0][0], Vector2.ZERO)
	for ring: PackedVector2Array in shape:
		for q: Vector2 in ring:
			box = box.expand(q)
	return box


## A capital's outline as solids (counter-clockwise) and holes (clockwise),
## its overlapping strokes merged into one.
func _letter(c: String, tall: float) -> Array[PackedVector2Array]:
	var ts := TextServerManager.get_primary_interface()
	var rid := _font.get_rids()[0]
	var px := 200
	var glyph := ts.font_get_glyph_index(rid, px, c.unicode_at(0), 0)
	var data := ts.font_get_glyph_contours(rid, px, glyph)
	var points: PackedVector3Array = data["points"]
	var ends: PackedInt32Array = data["contours"]
	var k := tall / (float(px) * CAP_HEIGHT)
	var solids: Array[PackedVector2Array] = []
	var holes: Array[PackedVector2Array] = []
	var forward := false
	var from := 0
	for last: int in ends:
		var ring := _curve(points.slice(from, last + 1), k)
		from = last + 1
		# the first outline is always a solid, and a hole runs the other way
		var turns := Geometry2D.is_polygon_clockwise(ring)
		if solids.is_empty():
			forward = turns
		var kind := solids if turns == forward else holes
		if turns:
			ring.reverse()
		kind.append(ring)
	var out := _merged(solids)
	for hole: PackedVector2Array in holes:
		out = _cut(out, hole)
	return out


## The outline's quadratic curves as short straight steps.
func _curve(raw: PackedVector3Array, k: float) -> PackedVector2Array:
	var n := raw.size()
	var bend: int = TextServer.CONTOUR_CURVE_TAG_OFF_CONIC
	var on: Array[Vector3] = []
	for i: int in n:
		var a := raw[i]
		var b := raw[(i + 1) % n]
		on.append(a)
		if int(a.z) == bend and int(b.z) == bend:
			var mid := (a + b) * 0.5
			on.append(Vector3(mid.x, mid.y, TextServer.CONTOUR_CURVE_TAG_ON))
	var out := PackedVector2Array()
	for i: int in on.size():
		var p := on[i]
		var here := Vector2(p.x, -p.y) * k
		if int(p.z) == TextServer.CONTOUR_CURVE_TAG_ON:
			out.append(here)
			continue
		var a := on[posmod(i - 1, on.size())]
		var b := on[(i + 1) % on.size()]
		for step: int in range(1, 8):
			var t := float(step) / 8.0
			var u := Vector2(a.x, a.y).lerp(Vector2(p.x, p.y), t)
			var q := u.lerp(Vector2(p.x, p.y).lerp(Vector2(b.x, b.y), t), t)
			out.append(Vector2(q.x, -q.y) * k)
	return out


func _merged(rings: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var solids: Array[PackedVector2Array] = []
	var holes: Array[PackedVector2Array] = []
	for ring: PackedVector2Array in rings:
		var now := ring
		var apart: Array[PackedVector2Array] = []
		for other: PackedVector2Array in solids:
			var both := Geometry2D.merge_polygons(now, other)
			var outer: Array[PackedVector2Array] = []
			for q: PackedVector2Array in both:
				if Geometry2D.is_polygon_clockwise(q):
					holes.append(q)
				else:
					outer.append(q)
			if outer.size() == 1:
				now = outer[0]
			else:
				apart.append(other)
		apart.append(now)
		solids = apart
	return solids + holes


func _cut(shape: Array[PackedVector2Array], hole: PackedVector2Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for ring: PackedVector2Array in shape:
		if Geometry2D.is_polygon_clockwise(ring):
			out.append(ring)
		else:
			out.append_array(Geometry2D.clip_polygons(ring, hole))
	return out


## The same letter with its edge moved out all round.
func _grown(shape: Array[PackedVector2Array], by: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for ring: PackedVector2Array in shape:
		var hole := Geometry2D.is_polygon_clockwise(ring)
		var one := ring.duplicate()
		if hole:
			one.reverse()
		# the engine's offset keeps only a few digits, so it is done large
		for i: int in one.size():
			one[i] *= 1000.0
		var join := Geometry2D.JOIN_MITER if hole else Geometry2D.JOIN_ROUND
		for q: PackedVector2Array in Geometry2D.offset_polygon(
			one, (-by if hole else by) * 1000.0, join
		):
			for i: int in q.size():
				q[i] /= 1000.0
			if hole:
				q.reverse()
			out.append(q)
	return out


## Stands the shape up as a solid, its face `depth` in front of `at`.
func _extrude(
	board: Node3D, shape: Array[PackedVector2Array], col: Color, at: Vector3, depth: float
) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var holes: Array[PackedVector2Array] = []
	var solids: Array[PackedVector2Array] = []
	for ring: PackedVector2Array in shape:
		if Geometry2D.is_polygon_clockwise(ring):
			holes.append(ring)
		else:
			solids.append(ring)
		for i: int in ring.size():
			var a := ring[i]
			var b := ring[(i + 1) % ring.size()]
			var out := (b - a).normalized()
			st.set_normal(Vector3(out.y, -out.x, 0.0))
			for v: Vector3 in [
				Vector3(a.x, a.y, depth),
				Vector3(b.x, b.y, 0.0),
				Vector3(b.x, b.y, depth),
				Vector3(a.x, a.y, depth),
				Vector3(a.x, a.y, 0.0),
				Vector3(b.x, b.y, 0.0)
			]:
				st.add_vertex(v)
	# a face with a hole is halved down the middle of the hole, so each half is
	# one plain outline to fill
	st.set_normal(Vector3.BACK)
	for face: PackedVector2Array in _halved(solids, holes):
		var fill := Geometry2D.triangulate_polygon(face)
		# clockwise is the front, and an outline runs the other way
		fill.reverse()
		for i: int in fill:
			st.add_vertex(Vector3(face[i].x, face[i].y, depth))
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	# the light brightens a face turned to it; the logo's colours are exact
	var paint := _paint(col if col == CREAM else col.darkened(FACE_LIGHT), 0.6)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = paint
	node.position = at
	board.add_child(node)


func _halved(
	solids: Array[PackedVector2Array], holes: Array[PackedVector2Array]
) -> Array[PackedVector2Array]:
	if holes.is_empty():
		return solids
	var box := _bounds([holes[0]], 0.0)
	var mid := box.get_center().x
	var out: Array[PackedVector2Array] = []
	for x: float in [mid - 50.0, mid]:
		var half := PackedVector2Array(
			[Vector2(x, -50.0), Vector2(x + 50.0, -50.0), Vector2(x + 50.0, 50.0), Vector2(x, 50.0)]
		)
		for ring: PackedVector2Array in solids:
			for piece: PackedVector2Array in Geometry2D.intersect_polygons(ring, half):
				var left: Array[PackedVector2Array] = [piece]
				for hole: PackedVector2Array in holes:
					left = _cut(left, hole)
				out.append_array(left)
	return out
