extends SceneTree
## Paints view/models/millie_portrait.png: the game's own Millie, sat for a
## picture, brushed over into oils (docs/specs/cutscenes.md, The piso).
## Needs a window (xvfb-run does):
##
##   godot --path . --script res://tools/paint_portrait.gd
##
## Run it again when Millie changes; never hand-edit the picture.

const OUT := "res://view/models/millie_portrait.png"
const SIZE := Vector2i(348, 420)
const BRUSH := 4  # px
const EYE := Vector3(-0.42, 0.86, -1.5)
const AIM := Vector3(0.02, 0.66, -0.2)
const FOV := 25.0
const SIT_TIME := 12.0  # s
const LOOKS := Vector2(-0.16, 0.12)  # rad, her head: up, and a little aside


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#c8793f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f0c79a")
	env.ambient_light_energy = 0.9
	we.environment = env
	vp.add_child(we)
	for look: Array in [
		[Vector3(-35.0, -160.0, 0.0), 2.2, "#ffe2b0"], [Vector3(-10.0, 60.0, 0.0), 1.4, "#ffb070"]
	]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = look[0]
		sun.light_energy = look[1]
		sun.light_color = Color(str(look[2]))
		vp.add_child(sun)
	var dog := DogBody.new()
	dog.build("mutt")
	vp.add_child(dog)
	var t := 0.0
	while t < SIT_TIME:
		dog.tick(1.0 / 30.0, 0.0)
		t += 1.0 / 30.0
	dog.neck.rotation.y = 0.0
	dog.head.rotation = Vector3(LOOKS.x, LOOKS.y, -0.05)
	var cam := Camera3D.new()
	cam.fov = FOV
	vp.add_child(cam)
	cam.look_at_from_position(EYE, AIM)
	cam.current = true
	for _i in 6:
		await process_frame
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_png(OUT)
	_paint(img).save_png(OUT)
	quit()


## Kuwahara's filter: each pixel takes the calmest of the four corners round
## it, which is what a flat brush does. Then a warm varnish and dark corners.
static func _paint(from: Image) -> Image:
	var w := from.get_width()
	var h := from.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var best := Color.BLACK
			var least := INF
			for corner in 4:
				var sum := Vector3.ZERO
				var sum2 := Vector3.ZERO
				var n := 0
				for j in range(0, BRUSH + 1, 2):
					for i in range(0, BRUSH + 1, 2):
						var px := x + (i if corner % 2 == 0 else -i)
						var py := y + (j if corner < 2 else -j)
						var c := from.get_pixel(clampi(px, 0, w - 1), clampi(py, 0, h - 1))
						var q := Vector3(c.r, c.g, c.b)
						sum += q
						sum2 += q * q
						n += 1
				var mean := sum / n
				var spread := sum2 / n - mean * mean
				var rough := spread.x + spread.y + spread.z
				if rough < least:
					least = rough
					best = Color(mean.x, mean.y, mean.z)
			var u := Vector2(float(x) / w - 0.5, float(y) / h - 0.5)
			var dab := (
				0.03 * sin(x * 0.31 + 5.0 * sin(y * 0.07)) * sin(y * 0.23 + 3.0 * sin(x * 0.05))
			)
			var tone := 1.0 - 0.75 * u.length_squared() + dab
			out.set_pixel(x, y, Color(best.r * tone * 1.03, best.g * tone, best.b * tone * 0.93))
	return out
