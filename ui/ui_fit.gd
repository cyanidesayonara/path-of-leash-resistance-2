class_name UiFit
extends Control
## Holds a full-screen menu and scales it down to fit a window smaller than
## the design size, never up: the menus are laid out for 1600x900, and at
## 1280x720 (CrazyGames' embed, a small laptop window) the title, the map
## and the pause menu ran off the bottom. The 3D and the HUD keep their
## pixel sizes. The menu's root fills this control, so UiMotion may still
## scale the root itself.

const DESIGN := Vector2(1600.0, 900.0)
## Smaller virtual frame on phones so menus scale up on high-DPI displays and stay
## readable and tappable on small landscape or portrait viewports.
const PHONE_DESIGN := Vector2(1120.0, 680.0)
const PHONE_MAX := 2.4

## Set by tests or --touch=1 to preview phone menu scaling on desktop.
static var force_phone := false


static func is_phone() -> bool:
	return (
		force_phone
		or DisplayServer.is_touchscreen_available()
		or OS.has_feature("web_android")
		or OS.has_feature("web_ios")
		or OS.has_feature("mobile")
	)


## The scale a window of `screen` pixels gets: at most 1 on desktop; scaled to
## PHONE_DESIGN (and allowed above 1 on high-DPI displays) on phones.
static func factor(screen: Vector2, phone := false) -> float:
	if screen.x <= 0.0 or screen.y <= 0.0:
		return 1.0
	if phone:
		return clampf(minf(screen.x / PHONE_DESIGN.x, screen.y / PHONE_DESIGN.y), 0.35, PHONE_MAX)
	return minf(1.0, minf(screen.x / DESIGN.x, screen.y / DESIGN.y))


## Puts `root` (a full-rect Control) under a UiFit added to `layer`.
static func wrap(layer: Node, root: Control) -> UiFit:
	var fit := UiFit.new()
	layer.add_child(fit)
	fit.add_child(root)
	return fit


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var screen := get_viewport().get_visible_rect().size
	var f := factor(screen, is_phone())
	scale = Vector2(f, f)
	position = Vector2.ZERO
	size = screen / f
