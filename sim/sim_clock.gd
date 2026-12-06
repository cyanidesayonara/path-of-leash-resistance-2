class_name SimClock
extends RefCounted
## The sim's own fixed step (ARCHITECTURE.md rule 2). The app feeds real
## frame time in; the clock says how many 120 Hz steps to run and how far the
## view should interpolate between the last two states.

const HZ := 120
const DT := 1.0 / HZ
## A long hitch runs at most this many steps, then drops time, so a stall
## never snowballs into a spiral of catch-up frames.
const MAX_STEPS := 12

var tick := 0
var _acc := 0.0


## Adds real time; returns the number of steps the caller must run now.
func advance(real_dt: float) -> int:
	_acc += maxf(real_dt, 0.0)
	var steps := int(_acc / DT)
	if steps > MAX_STEPS:
		steps = MAX_STEPS
		_acc = 0.0
	else:
		_acc -= steps * DT
	tick += steps
	return steps


## 0..1: where the present lies between the previous and the latest step.
func alpha() -> float:
	return clampf(_acc / DT, 0.0, 1.0)
