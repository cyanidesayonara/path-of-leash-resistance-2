class_name HudSpots
extends RefCounted
## Where the HUD's panels live, so no two cover each other: Santtu's PR 116
## playtest found the feel card drawn over the walk's goals list, both in
## the top-left corner. Each spot is a corner or a middle, how far in from
## its edge it starts, and the most room its panel may take;
## tests/unit/test_hud_spots.gd checks that no two overlap in the smallest
## window laid out for, and tools/hud_fit.gd that what goes in a spot fits.

enum Corner { TOP_LEFT, TOP_CENTER, TOP_RIGHT, BOTTOM_CENTER, BOTTOM_LEFT, BOTTOM_RIGHT }

const MARGIN := 16.0
## Every panel in a spot: what is said in the street keeps off them (SpeechBubbles).
const PANELS := &"hud_panels"
## The smallest window laid out for; under it the menus shrink (UiFit).
const SMALLEST := Vector2(1280, 720)
## The walk's goals and phone (MissionHud).
const GOALS := {"corner": Corner.TOP_LEFT, "from": MARGIN, "room": Vector2(380, 340)}
## The place banner, and under it a line per pair of the combo bar.
const PLACE := {"corner": Corner.TOP_CENTER, "from": 10.0, "room": Vector2(480, 46)}
const COMBOS := {"corner": Corner.TOP_CENTER, "from": 64.0, "room": Vector2(480, 134)}
## The combo lines of two pairs: low on the right, as the humans walk ahead and what
## they say is at the top.
const COMBOS_OF_TWO := {"corner": Corner.BOTTOM_RIGHT, "from": 256.0, "room": Vector2(480, 108)}
## What is worth a look, and the button for it (LookPrompt).
const LOOK := {"corner": Corner.TOP_CENTER, "from": 204.0, "room": Vector2(480, 56)}
## The feel card item being tried (FeelCardPanel, playtests only).
const CARD := {"corner": Corner.TOP_RIGHT, "from": MARGIN, "room": Vector2(380, 340)}
## A boss's banner, over the controls legend, and the business prompt: in
## the same place, or over the banner when there is a boss.
const BOSS := {"corner": Corner.BOTTOM_CENTER, "from": 66.0, "room": Vector2(720, 84)}
const PROMPT := {"corner": Corner.BOTTOM_CENTER, "from": 66.0, "room": Vector2(720, 90)}
const PROMPT_OVER_BOSS := {"corner": Corner.BOTTOM_CENTER, "from": 160.0, "room": Vector2(720, 90)}
## The small map (MiniMap), over the controls legend.
const MAP := {"corner": Corner.BOTTOM_LEFT, "from": 66.0, "room": Vector2(188, 188)}
const ALL := {
	"goals": GOALS,
	"place": PLACE,
	"combos": COMBOS,
	"combos of two": COMBOS_OF_TWO,
	"look": LOOK,
	"card": CARD,
	"boss": BOSS,
	"prompt": PROMPT_OVER_BOSS,
	"map": MAP,
}


## Where a panel of `size` in `spot` sits in a window of `screen`.
static func place(spot: Dictionary, size: Vector2, screen: Vector2) -> Vector2:
	var from: float = spot["from"]
	match spot["corner"]:
		Corner.TOP_RIGHT:
			return Vector2(screen.x - MARGIN - size.x, from)
		Corner.TOP_CENTER:
			return Vector2((screen.x - size.x) * 0.5, from)
		Corner.BOTTOM_CENTER:
			return Vector2((screen.x - size.x) * 0.5, screen.y - from - size.y)
		Corner.BOTTOM_LEFT:
			return Vector2(MARGIN, screen.y - from - size.y)
		Corner.BOTTOM_RIGHT:
			return Vector2(screen.x - MARGIN, screen.y - from) - size
	return Vector2(MARGIN, from)


## Holds `panel` in a middle or a right-hand low `spot`, whatever size it and the window take:
## it grows away from its edge, and from the middle both ways.
static func pin(panel: Control, spot: Dictionary) -> void:
	panel.add_to_group(PANELS)
	var from: float = spot["from"]
	var right: bool = spot["corner"] == Corner.BOTTOM_RIGHT
	var low: bool = right or spot["corner"] == Corner.BOTTOM_CENTER
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM if low else Control.PRESET_CENTER_TOP)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	if right:
		panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN if low else Control.GROW_DIRECTION_END
	panel.offset_top = -from if low else from
	panel.offset_bottom = panel.offset_top
	# the preset keeps a panel already on screen where it was
	panel.offset_left = -MARGIN if right else 0.0
	panel.offset_right = panel.offset_left


## The room `spot` may take in a window of `screen`.
static func rect(spot: Dictionary, screen: Vector2) -> Rect2:
	var room: Vector2 = spot["room"]
	return Rect2(place(spot, room, screen), room)


## The widest a panel in `spot` may grow.
static func width(spot: Dictionary) -> float:
	var room: Vector2 = spot["room"]
	return room.x
