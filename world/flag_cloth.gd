class_name FlagCloth
extends RefCounted
## The real flags on Badalona's town hall (tools/make_flags.py draws the sheet):
## each on its own staff, in the wind (world/shaders/flag.gdshader).

const CLOTH := preload("res://world/shaders/flag.gdshader")
const SHEET := preload("res://world/textures/flags.webp")
const ROWS := 4
const EDGE := 0.003  # of a flag left off, so none shows its neighbor's edge
const COLS := 18
const DOWN := 5
const SIZE := Vector2(1.68, 1.12)  # m; the shader lays out the first of the two


## Flag `row` of the sheet (from the top: Badalona, Catalonia, Spain, Europe), its
## upper corner at `at` on the staff. Every point of it starts at the staff: which way
## it flies is the wind's.
static func hang(t: ToyMesh, row: int, at: Vector3, cache: Dictionary[String, Material]) -> void:
	var key := "_flags"
	if not cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = CLOTH
		m.set_shader_parameter("cloth", SHEET)
		m.set_shader_parameter("span", SIZE.x)
		cache[key] = m
	var st := t.raw(cache[key])
	var corners: Array[Vector2] = [
		Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)
	]
	for cell in COLS * DOWN:
		@warning_ignore("integer_division")
		var from := Vector2(cell % COLS, cell / COLS)
		for c in corners:
			var on := (from + c) / Vector2(COLS, DOWN)
			st.set_normal(t.frame.basis * Vector3.BACK)
			st.set_color(Color(row * 0.1, 0.0, 0.0))
			st.set_uv(Vector2(on.x, (row + lerpf(EDGE, 1.0 - EDGE, on.y)) / ROWS))
			st.set_uv2(on)
			st.add_vertex(t.frame * (at + Vector3.DOWN * on.y * SIZE.y))
