class_name AudioMute
extends RefCounted
## The game's one mute: the Master bus, so music, effects, the leash and the
## rain all fall silent together, from the first frame a saved mute is read
## (a mute held only by the music let a level start play for a moment).
## The player's mute and a web portal's (PortalSdk) are kept apart: either
## one silences the bus, and lifting one leaves the other.

static var _own := false
static var _portal := false


static func set_muted(m: bool) -> void:
	_own = m
	_apply()


## The player's own mute (N, the saved setting), not the portal's.
static func is_muted() -> bool:
	return _own


static func set_portal(m: bool) -> void:
	if m == _portal:
		return
	_portal = m
	_apply()


static func _apply() -> void:
	AudioServer.set_bus_mute(_master(), _own or _portal)


static func _master() -> int:
	return AudioServer.get_bus_index("Master")
