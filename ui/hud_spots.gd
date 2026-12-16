class_name HudSpots
extends RefCounted
## Where the HUD's corner panels live, so no two cover each other: Santtu's
## PR 116 playtest found the feel card drawn over the walk's goals list,
## both in the top-left corner. Each spot is a corner and the most room its
## panel may take; tests/unit/test_hud_spots.gd checks that no two overlap
## in the smallest window the game allows (main.gd sets it). Backlog 60
## places the rest and makes each panel keep to its room.

enum Corner { TOP_LEFT, TOP_CENTER, TOP_RIGHT }

const MARGIN := 16.0
## The smallest window the game may be sized to.
const SMALLEST := Vector2(1280, 720)
## The walk's goals and phone (MissionHud).
const GOALS := {"corner": Corner.TOP_LEFT, "room": Vector2(380, 340)}
## The place banner (y 10) and, below it, a line per player of the combo
## bar (ComboHud.TOP), centred.
const STRIP := {"corner": Corner.TOP_CENTER, "room": Vector2(480, 134)}
## The feel card item being tried (FeelCardPanel, playtests only).
const CARD := {"corner": Corner.TOP_RIGHT, "room": Vector2(380, 340)}
const ALL := {"goals": GOALS, "strip": STRIP, "card": CARD}


## Where a panel of `size` in `spot` sits in a window of `screen`.
static func place(spot: Dictionary, size: Vector2, screen: Vector2) -> Vector2:
	var corner: Corner = spot["corner"]
	if corner == Corner.TOP_RIGHT:
		return Vector2(screen.x - MARGIN - size.x, MARGIN)
	if corner == Corner.TOP_CENTER:
		return Vector2((screen.x - size.x) * 0.5, 0.0)
	return Vector2(MARGIN, MARGIN)


## The room `spot` may take in a window of `screen`.
static func rect(spot: Dictionary, screen: Vector2) -> Rect2:
	var room: Vector2 = spot["room"]
	return Rect2(place(spot, room, screen), room)


## The widest a panel in `spot` may grow.
static func width(spot: Dictionary) -> float:
	var room: Vector2 = spot["room"]
	return room.x
