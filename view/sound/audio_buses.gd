class_name AudioBuses
extends RefCounted
## The mixer: Music and Effects buses under Master, made at boot from code
## so the settings menu can set each one's volume. A player on a bus that
## was never made plays on Master, so tests that skip boot still sound.

const MUSIC := &"Music"
const EFFECTS := &"Effects"
const MASTER := &"Master"
## A film's own sound, heard while the walk under it is hushed.
const FILM := &"Film"
## The quietest a slider goes before it is silence.
const FLOOR_DB := -60.0


static func ensure() -> void:
	for bus_name: StringName in [MUSIC, EFFECTS, FILM]:
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus_name)
		AudioServer.set_bus_send(i, MASTER)


## Silences the walk's buses under a film, or gives them back. The film's
## follows the effects slider. Master is the player's mute (AudioMute).
static func hush(on: bool) -> void:
	for bus_name: StringName in [MUSIC, EFFECTS]:
		var i := AudioServer.get_bus_index(bus_name)
		if i >= 0:
			AudioServer.set_bus_mute(i, on)
	var film := AudioServer.get_bus_index(FILM)
	var fx := AudioServer.get_bus_index(EFFECTS)
	if film >= 0 and fx >= 0:
		AudioServer.set_bus_volume_db(film, AudioServer.get_bus_volume_db(fx))


## Sets a bus's volume from a 0-1 slider, on a perceptual (squared) curve.
static func set_level(bus_name: StringName, level: float) -> void:
	var i := AudioServer.get_bus_index(bus_name)
	if i < 0:
		return
	AudioServer.set_bus_volume_db(i, db_of(level))


static func db_of(level: float) -> float:
	var l := clampf(level, 0.0, 1.0)
	if l <= 0.001:
		return FLOOR_DB
	return maxf(FLOOR_DB, linear_to_db(l * l))
