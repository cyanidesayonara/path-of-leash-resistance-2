class_name AudioMute
extends RefCounted
## The game's one mute: the Master bus, so music, effects, the leash and the
## rain all fall silent together, from the first frame a saved mute is read
## (a mute held only by the music let a level start play for a moment).


static func set_muted(m: bool) -> void:
	AudioServer.set_bus_mute(_master(), m)


static func is_muted() -> bool:
	return AudioServer.is_bus_mute(_master())


static func _master() -> int:
	return AudioServer.get_bus_index("Master")
