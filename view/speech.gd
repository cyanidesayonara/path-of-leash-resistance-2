class_name Speech
extends Node3D
## Something said, thought or heard in the street (docs/specs/speech.md), at the place it
## comes from: just over whoever says it. Whoever puts it there sets `text` and shows or
## hides it; ui/speech_bubbles.gd draws it as a bubble on the screen.

enum Kind { SAY, SHOUT, THINK, SOUND }

const GROUP := &"speech"
const HEARD: Dictionary[Kind, float] = {
	Kind.SAY: 16.0, Kind.SHOUT: 34.0, Kind.THINK: 40.0, Kind.SOUND: 40.0  # m from the camera
}

## In English, as data/words has it, or in the tongue of whoever says it.
var text := ""
var kind := Kind.SAY
## Your own human's: it goes before all others, wherever they stand.
var yours := false
## A color on its edge that means something (trouble, a catch), or none.
var tint := Color.TRANSPARENT


static func open(parent: Node, p_kind: Kind, p_text := "", at := Vector3.ZERO) -> Speech:
	var s := Speech.new()
	s.kind = p_kind
	s.text = p_text
	s.position = at
	s.visible = false
	s.add_to_group(GROUP)
	parent.add_child(s)
	return s


func is_heard(far: float) -> bool:
	return yours or far <= HEARD[kind]
