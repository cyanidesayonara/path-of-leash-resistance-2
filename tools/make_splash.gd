extends SceneTree
## Photographs boot_splash.png: what is on screen while the game loads, in
## place of the engine's own logo. The game's own Millie sits in the game's
## own Gràcia, and the series logo (Wordmark, docs/SERIES.md) stands by her,
## cut out of a block in 3D. Needs a window (xvfb-run does):
##
##   godot --path . --script res://tools/make_splash.gd [-- --out=PATH]
##
## Run it again when Millie or the street change; never hand-edit the
## picture. Then `python tools/pack_splash.py`, which halves its size: the
## web pack is short of room. tests/unit/test_boot_splash.gd holds the settings to it.

const OUT := "res://boot_splash.png"
const SIZE := Vector2i(1920, 1080)
const SUPERSAMPLE := 2.0
const LAYOUT := "res://data/layouts/gracia_loop.json"
## Where she sits, and which way she and the camera look.
const SPOT := Vector3(74.0, 0.15, 269.0)
const YAW := 5.3  # rad, the camera's side of her
const EYE := Vector3(0.62, 0.42, 1.75)  # m from her, before the turn
const AIM := Vector3(0.62, 0.48, 0.0)
const FOV := 38.0
const TURNED := 0.25  # rad, her body off the camera's line
const LOOKS_UP := Vector2(-0.56, 0.22)  # rad, her head: up, and to the leash
const SIT_TIME := 12.0  # s, long enough to have sat down
const LEASH_RADIUS := 0.011
const HAND := Vector3(1.42, 1.95, -0.55)  # m from her: past the top of the frame
const SAG := 0.09
## The logo: metres across its three lines, and where it stands.
const LOGO_WIDE := 5.0
const LOGO_AT := Vector2(0.68, 0.36)  # of the picture
const LOGO_SHARE := 0.525  # of the picture's width, clear of a 16:10 crop
const LOGO_TURN := Vector3(-4.0, -10.0, 0.0)  # degrees
const LETTER_DEPTH := 0.2
const RIM := 0.075  # of a line's size
const GLYPH_PX := 200
## Levels a color is rounded to: one off at most, which nobody can see, and a
## third less to download. The web page and the game each carry the picture.
const ROUNDED := 3

var _args: Dictionary[String, String] = {}


func _initialize() -> void:
	root.add_child(QuitGuard.new())
	_run.call_deferred()


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var kv := arg.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			_args[kv[0]] = kv[1]
	var street := _port(false)
	var logo := _port(true)
	_street(street)
	_logo(logo)
	for i: int in 12:
		await process_frame
	var img := street.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var letters := logo.get_texture().get_image()
	letters.convert(Image.FORMAT_RGBA8)
	var used := letters.get_used_rect()
	var mid := Vector2(img.get_size()) * LOGO_AT
	img.blend_rect(letters, used, Vector2i(mid - used.size * 0.5))
	img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	img.convert(Image.FORMAT_RGB8)
	img = _rounded(img)
	var out: String = _args.get("out", OUT)
	var err := img.save_png(out)
	print(
		"splash: ", "OK" if err == OK else "FAILED", " corner ", img.get_pixel(2, 2).to_html(false)
	)
	quit(0 if err == OK else 1)


static func _rounded(img: Image) -> Image:
	var bytes := img.get_data()
	for i in bytes.size():
		@warning_ignore("integer_division")
		bytes[i] = mini((bytes[i] + 1) / ROUNDED * ROUNDED, 255)
	return Image.create_from_data(img.get_width(), img.get_height(), false, img.get_format(), bytes)


func _port(clear: bool) -> SubViewport:
	var port := SubViewport.new()
	var scale := 0.5 if _args.has("quick") else _num("scale", SUPERSAMPLE)
	port.size = Vector2i(SIZE * scale)
	port.msaa_3d = Viewport.MSAA_4X
	port.own_world_3d = true
	port.transparent_bg = clear
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(port)
	return port


func _num(key: String, plain: float) -> float:
	return _args[key].to_float() if _args.has(key) else plain


## Gràcia in the day's light, and Millie on the end of the leash.
func _street(port: SubViewport) -> void:
	var reader := DataReader.new()
	var layout := LayoutFiles.load_layout(LAYOUT, reader)
	port.add_child(GreyboxBuilder.build(layout))
	var look := Look.new()
	port.add_child(look)
	var opts: Dictionary[String, String] = {"lens": "off", "light": _args.get("light", "golden")}
	look.setup(opts, null, BarriStyle.load_id(layout.style, reader))
	var side := Basis(Vector3.UP, _num("yaw", YAW))
	var dog := DogBody.new()
	port.add_child(dog)
	dog.build("mutt")
	dog.position = SPOT
	dog.rotation.y = _num("yaw", YAW) + PI + TURNED
	for i: int in roundi(SIT_TIME * 60.0):
		dog.tick(1.0 / 60.0)
	dog.neck.rotation = Vector3(_num("up", LOOKS_UP.x) * 0.45, _num("side", LOOKS_UP.y) * 0.4, 0.0)
	dog.head.rotation = Vector3(
		_num("up", LOOKS_UP.x) * 0.45, _num("side", LOOKS_UP.y) * 0.55, 0.08
	)
	var hand := SPOT + side * HAND
	_leash(port, dog.clip_leash(hand), hand, dog)
	var cam := Camera3D.new()
	cam.fov = FOV
	port.add_child(cam)
	cam.current = true
	cam.look_at_from_position(SPOT + side * EYE, SPOT + side * AIM)


## The rope as the game draws it, from her collar to whoever holds it.
func _leash(port: SubViewport, clip: Vector3, hand: Vector3, dog: DogBody) -> void:
	var center := PackedVector3Array()
	for i: int in 41:
		var t := i / 40.0
		center.append(clip.lerp(hand, t) + Vector3.DOWN * SAG * sin(t * PI))
	dog.wear_leash(center, LEASH_RADIUS)
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	pos.resize(center.size() * RopeView.SIDES)
	nor.resize(pos.size())
	RopeView.write_tube(center, LEASH_RADIUS, pos, nor)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = nor
	arrays[Mesh.ARRAY_INDEX] = RopeView.tube_index(center.size(), RopeView.SIDES)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _paint(RopeView.COLORS[0], 0.6)
	port.add_child(node)


func _paint(col: Color, rough := 0.75) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


## The title screen's logo, line for line, as a block of letters under its
## own lamp, so its colors are exact and it throws nothing on the street.
func _logo(port: SubViewport) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d9d3ea")
	env.ambient_light_energy = 0.42
	var holder := WorldEnvironment.new()
	holder.environment = env
	port.add_child(holder)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#fff0d2")
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-42.0, -34.0, 0.0)
	port.add_child(sun)
	var words := Wordmark.new(1000.0)
	var k := LOGO_WIDE / words.measure
	var board := Node3D.new()
	port.add_child(board)
	board.rotation_degrees = LOGO_TURN + Vector3(0.0, 0.0, rad_to_deg(-Wordmark.TILT))
	var mid := words.custom_minimum_size * 0.5
	for l in words.lines():
		_word(board, l, mid, k)
	var cam := Camera3D.new()
	cam.fov = 20.0
	port.add_child(cam)
	cam.current = true
	var wide := words.custom_minimum_size.x * k / LOGO_SHARE
	var back := wide / (2.0 * tan(deg_to_rad(cam.fov) * 0.5) * SIZE.x / SIZE.y)
	cam.position = Vector3(0.0, 0.0, back)
	words.free()


## A line of letters: the face, a cream rim round it, and the warm brown
## drop behind. `mid` is the logo's middle and `k` metres to its pixel.
func _word(board: Node3D, l: Dictionary, mid: Vector2, k: float) -> void:
	var px: int = l["px"]
	var track: float = l["track"]
	var text: String = l["text"]
	var at: Vector2 = l["at"]
	var fill: Color = l["fill"]
	var face := Wordmark.face(px, track)
	for i: int in text.length():
		if text[i] == " ":
			continue
		var along := face.get_string_size(text.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var from := Vector3(at.x + along - mid.x, mid.y - at.y, 0.0) * k
		var shape := _letter(text[i], px * k)
		var edge := _grown(shape, px * k * RIM)
		_extrude(board, shape, fill, from + Vector3(0.0, 0.0, 0.05), LETTER_DEPTH)
		_extrude(board, edge, Wordmark.CREAM, from, LETTER_DEPTH)
		var under := from + Vector3(0.0, -px * k * 0.035, -LETTER_DEPTH)
		_extrude(board, edge, Wordmark.DROP, under, LETTER_DEPTH)


func _bounds(shape: Array[PackedVector2Array], tall: float) -> Rect2:
	if shape.is_empty():
		return Rect2(0.0, 0.0, tall * 0.42, tall)
	var box := Rect2(shape[0][0], Vector2.ZERO)
	for ring: PackedVector2Array in shape:
		for q: Vector2 in ring:
			box = box.expand(q)
	return box


## A letter at this size, its outline as solids (counter-clockwise) and holes (clockwise),
## its overlapping strokes merged into one.
func _letter(c: String, size: float) -> Array[PackedVector2Array]:
	var ts := TextServerManager.get_primary_interface()
	var rid := Wordmark.face(GLYPH_PX, 0.0).get_rids()[0]
	var px := GLYPH_PX
	var glyph := ts.font_get_glyph_index(rid, px, c.unicode_at(0), 0)
	var data := ts.font_get_glyph_contours(rid, px, glyph)
	var points: PackedVector3Array = data["points"]
	var ends: PackedInt32Array = data["contours"]
	var k := size / px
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
		out = _cut(out, _plain(hole))
	return out


## The biggest part of an outline that crosses itself: thickening the A
## turns the tip of its counter inside out.
func _plain(ring: PackedVector2Array) -> PackedVector2Array:
	var big := PackedVector2Array()
	for q: Vector2 in ring:
		big.append(q * 1000.0)
	var best := PackedVector2Array()
	var most := 0.0
	for piece: PackedVector2Array in Geometry2D.merge_polygons(big, PackedVector2Array()):
		var area := 0.0
		for i: int in piece.size():
			area += piece[i].cross(piece[(i + 1) % piece.size()]) * 0.5
		if absf(area) > most:
			most = absf(area)
			best = piece
	if Geometry2D.is_polygon_clockwise(best):
		best.reverse()
	for i: int in best.size():
		best[i] /= 1000.0
	return best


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
	var faces := SurfaceTool.new()
	faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	faces.set_normal(Vector3.BACK)
	for face: PackedVector2Array in _halved(solids, holes):
		var fill := Geometry2D.triangulate_polygon(face)
		# clockwise is the front, and an outline runs the other way
		fill.reverse()
		for i: int in fill:
			faces.add_vertex(Vector3(face[i].x, face[i].y, depth))
	var node := MeshInstance3D.new()
	node.mesh = faces.commit(st.commit())
	var side := _paint(col, 0.6)
	side.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.set_surface_override_material(0, side)
	# the logo's colors are exact: no lamp changes a face
	var front := _paint(col)
	front.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	front.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.set_surface_override_material(1, front)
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
