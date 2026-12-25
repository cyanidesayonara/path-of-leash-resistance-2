class_name Unicycle
extends RefCounted
## What the juggler of Tibidabo rides and throws (docs/specs/tibidabo.md),
## after PoLR 1's: a tall unicycle, its saddle over a chain and a pair of
## pedals, and four pins in the air between two hands. HazardView hangs the
## bicycle's own wheel and cranks on it and seats the rider.

const HUB := 0.32  # m, the wheel's radius
const PEDALS := 0.75  # m, the cranks' height
const SADDLE := 1.19
const HANDS := Vector3(0.17, 1.62, -0.36)  # m, where a pin leaves and lands
const THROW := 0.62  # m a pin rises over the hands
const PINS := 4
const LAP := 1.5  # s for one pin's throw and return
const SPIN := 2.0  # turns in the air
const CHROME := Color("#a9adb3")
const SADDLE_TAN := Color("#7a4630")
const PIN_COLORS: Array[Color] = [
	Color("#e5484d"), Color("#f5ead6"), Color("#16b8c4"), Color("#f5a524")
]


## The frame and the pins; the pins come back to be thrown.
static func build(root: Node3D) -> Array[Node3D]:
	var chrome := SkinMesh.flat(CHROME, 0.3)
	var frame := Node3D.new()
	frame.name = "Frame"
	root.add_child(frame)
	for side: float in [-1.0, 1.0]:
		var hub := Vector3(side * 0.06, HUB, 0.0)
		var crown := Vector3(side * 0.05, PEDALS, 0.0)
		Carved.limb(frame, hub, crown, 0.014, 0.014, chrome)
	Carved.limb(frame, Vector3(0.0, PEDALS, 0.0), Vector3(0.0, SADDLE, 0.02), 0.02, 0.017, chrome)
	Carved.ball(
		frame, Vector3(0.075, 0.035, 0.14), Vector3(0.0, SADDLE, 0.03), SkinMesh.flat(SADDLE_TAN)
	)
	var pins: Array[Node3D] = []
	for k in PINS:
		pins.append(_pin(root, PIN_COLORS[k]))
	return pins


## Puts the pins where they are `time` seconds in: across from one hand to
## the other in a high arc, round once and a bit, and back.
static func throw(pins: Array[Node3D], time: float) -> void:
	for k in pins.size():
		var lap := fposmod(time / LAP + float(k) / pins.size(), 1.0) * 2.0
		var u := fposmod(lap, 1.0)
		var from := -1.0 if lap < 1.0 else 1.0
		var x := lerpf(from, -from, u) * HANDS.x
		var up := 4.0 * u * (1.0 - u) * THROW
		pins[k].position = Vector3(x, HANDS.y + up, HANDS.z)
		pins[k].rotation = Vector3(-TAU * SPIN * u, 0.0, 0.0)


static func _pin(root: Node3D, color: Color) -> Node3D:
	var out := Node3D.new()
	root.add_child(out)
	var paint := SkinMesh.flat(color, 0.45)
	var white := SkinMesh.flat(Color("#f3ead8"), 0.5)
	Carved.limb(out, Vector3(0, -0.17, 0), Vector3(0, -0.02, 0), 0.012, 0.016, white)
	Carved.limb(out, Vector3(0, 0.0, 0), Vector3(0, 0.1, 0), 0.02, 0.038, paint)
	Carved.weld(out)
	return out
