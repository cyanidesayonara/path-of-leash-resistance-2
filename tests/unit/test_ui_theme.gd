extends TestCase
## The UI theme (ART_DIRECTION.md, UI): both faces load, every role a
## screen names is a variation the theme defines, and no screen sets its
## own colours or sizes where a role says it.

const SCREENS: Array[String] = [
	"res://ui/title_screen.gd",
	"res://ui/pause_menu.gd",
	"res://ui/settings_menu.gd",
	"res://ui/dog_picker.gd",
	"res://ui/results_card.gd",
	"res://ui/transit_map.gd",
	"res://ui/mission_menu.gd",
	"res://ui/mission_hud.gd",
	"res://ui/controls_legend.gd",
]


func test_both_faces_load_from_the_project() -> void:
	for path: String in [UiTheme.DISPLAY_FONT, UiTheme.BODY_FONT]:
		check(ResourceLoader.exists(path), "%s is imported" % path)
		var f: Resource = load(path)
		check(f is FontFile, "%s is a font" % path)
	var d := UiTheme.display(800)
	check(d is FontVariation, "a weight is a variation")
	check(d == UiTheme.display(800), "cached")


func test_every_role_a_screen_names_is_defined() -> void:
	var t := UiTheme.build()
	for role in UiTheme.VARIATIONS:
		check(t.get_type_variation_base(role) != &"", "%s is a variation" % role)
	var re := RegEx.create_from_string('theme_type_variation = "(\\w+)"')
	for path in SCREENS:
		var text := FileAccess.get_file_as_string(path)
		for m in re.search_all(text):
			var role := m.get_string(1)
			check(UiTheme.VARIATIONS.has(role), "%s names %s, which the theme lists" % [path, role])


func test_no_role_shares_an_engine_class_name() -> void:
	for role in UiTheme.VARIATIONS:
		check(not ClassDB.class_exists(role), "%s is not an engine class" % role)


func test_install_puts_the_roles_in_the_default_theme() -> void:
	UiTheme.install()
	var def := ThemeDB.get_default_theme()
	check_eq(def.get_color("font_color", "Kicker"), UiTheme.SAFFRON, "a kicker is saffron")
	check_eq(def.get_type_variation_base("MenuRow"), &"Button", "a menu row is a button")
	check(def.default_font is FontVariation, "the default font is Inter")


func test_stars_draw_ten_points() -> void:
	var pts := UiShapes.star_points(Vector2.ZERO, 10.0)
	check_eq(pts.size(), 10, "five points, five notches")
	check(absf(pts[0].y + 10.0) < 0.001, "the first point is straight up")
