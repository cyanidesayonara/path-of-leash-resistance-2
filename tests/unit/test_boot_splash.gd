extends TestCase
## The window opens on the game's own picture, never the engine's logo, and
## the picture covers a window of any shape without cutting the logo.

const COVER := 4  # application/boot_splash/stretch_mode
const NARROW := 1.6  # 16:10, the narrowest window the logo must survive


func _picture() -> Image:
	var path: String = ProjectSettings.get_setting("application/boot_splash/image", "")
	check_eq(path, "res://boot_splash.png", "boot_splash/image")
	return Image.load_from_file(ProjectSettings.globalize_path(path))


func test_the_window_opens_on_our_picture() -> void:
	var img := _picture()
	check(img != null, "the picture loads")
	if img == null:
		return
	check_eq(img.get_size(), Vector2i(1920, 1080), "16:9, as the window is")
	var mode: int = ProjectSettings.get_setting("application/boot_splash/stretch_mode")
	check_eq(mode, COVER, "it covers the window")


func test_the_logo_survives_a_narrower_window() -> void:
	var img := _picture()
	if img == null:
		return
	var size := img.get_size()
	var cut := roundi((size.x - size.y * NARROW) * 0.5)
	var left := size.x
	var right := 0
	for y in range(0, size.y, 2):
		for x in range(size.x >> 2, size.x, 2):
			if _is_rgb(img.get_pixel(x, y), Wordmark.LEASH):
				left = mini(left, x)
				right = maxi(right, x)
	check(right > left, "LEASH and the 2 are in the series red")
	check(right < size.x - cut, "the 2 ends at %d, inside %d" % [right, size.x - cut])
	check(left > size.x * 0.4, "LEASH starts at %d, clear of Millie" % left)


static func _is_rgb(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.02
