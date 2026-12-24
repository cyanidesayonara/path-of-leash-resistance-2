class_name EaseSpring
extends RefCounted
## Something that goes where it is sent without a jolt: it gathers speed and
## slows down, however far it goes and however long a frame takes (a critically
## damped spring, solved exactly). A dog's head uses one for where she looks.

var at := Vector3.ZERO
var _rate := Vector3.ZERO


## Moves on by `dt` toward `to`, most of the way there in 4 / `speed` s.
func step(to: Vector3, speed: float, dt: float) -> Vector3:
	var gap := at - to
	var push := (_rate + gap * speed) * dt
	var left := exp(-speed * dt)
	at = to + (gap + push) * left
	_rate = (_rate - push * speed) * left
	return at
