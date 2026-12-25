class_name UiFit
extends Control
## Holds a full-screen menu and scales it down to fit a window smaller than
## the design size, never up: the menus are laid out for 1600x900, and at
## 1280x720 (CrazyGames' embed, a small laptop window) the title, the map
## and the pause menu ran off the bottom. The 3D and the HUD keep their
## pixel sizes. The menu's root fills this control, so UiMotion may still
## scale the root itself.

const DESIGN := Vector2(1600.0, 900.0)


## The scale a window of `screen` pixels gets: at most 1.
static func factor(screen: Vector2) -> float:
	if screen.x <= 0.0 or screen.y <= 0.0:
		return 1.0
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
	var f := factor(screen)
	scale = Vector2(f, f)
	position = Vector2.ZERO
	size = screen / f
