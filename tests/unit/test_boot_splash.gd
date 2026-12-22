extends TestCase
## The window opens on the game's own picture, never the engine's logo, and
## a window of another shape is filled with the picture's own sky.


func test_the_window_opens_on_our_picture() -> void:
	var path: String = ProjectSettings.get_setting("application/boot_splash/image", "")
	check_eq(path, "res://boot_splash.png", "boot_splash/image")
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	check(img != null, "the picture loads")
	if img == null:
		return
	check_eq(img.get_size(), Vector2i(1280, 720), "16:9, as the window is")
	var fill: Color = ProjectSettings.get_setting("application/boot_splash/bg_color")
	var sky := img.get_pixel(2, 2)
	var off := maxf(absf(fill.r - sky.r), maxf(absf(fill.g - sky.g), absf(fill.b - sky.b)))
	check(off < 0.02, "the fill round it matches its sky (off by %.3f)" % off)
