class_name OffGround
extends RefCounted
## Where a dog's paws go with no ground under them (DogBody): folded in a leap
## (docs/specs/dog-traits.md), paddling in the sea (docs/specs/swimming.md).
## Offsets from where each paw stands, or in place of it.

const STROKES := 1.7  # a second
const ROUND := 0.085  # m, the circle a forepaw paddles
## The pose she swims in (DogBody.CHANNELS): head high, tail out behind.
const SWIM: Dictionary[String, float] = {
	"drop": 0.07, "pitch": 0.2, "neck": 0.3, "head": 0.05, "tail": -0.25, "ears": 0.25
}


## In the air: forelegs folded over the bench and then reaching for the
## ground, hind legs trailing and then drawn up after them.
static func leap(front: bool, air: float) -> Vector3:
	var over := sin(clampf(air, 0.0, 1.0) * PI)
	if front:
		return Vector3(0.0, 0.2 * over, lerpf(-0.06, -0.2, air))
	var late := smoothstep(0.25, 0.9, air)
	return Vector3(0.0, 0.05 + 0.17 * over * late, lerpf(0.24, -0.02, late))


## Afloat: leg `i` going round, each across from the next, the hind ones less.
static func paddle(front: bool, i: int, time: float) -> Vector3:
	var a := TAU * (time * STROKES + (0.5 if i in [1, 2] else 0.0))
	var big := ROUND if front else ROUND * 0.7
	var rest := Vector3(0.0, 0.12, -0.09) if front else Vector3(0.0, 0.1, 0.07)
	return rest + Vector3(0.0, sin(a), -cos(a)) * big
