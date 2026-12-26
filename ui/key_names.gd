class_name KeyNames
extends RefCounted
## What a line calls the controls (docs/specs/controls.md). A line that names
## one says "{sprint}", and `fill` puts in the key or the button the player
## has there, so no line goes stale when they choose their own or pick up a
## pad. The app sets `names`.

const DEFAULTS: Dictionary[String, String] = {
	"move": "WASD",
	"sprint": "Shift",
	"plant": "Space",
	"sniff": "E",
	"mark": "Q",
	"dig": "F",
}

static var names: Dictionary[String, String] = DEFAULTS.duplicate()
## Whether the last thing pressed was a pad's.
static var on_pad := false


## `line` in the player's language, with their keys in it.
static func fill(line: String) -> String:
	var said: Dictionary[String, String] = {}
	for action in names:
		said[action] = Words.t(names[action])
	return Words.t(line).format(said)
