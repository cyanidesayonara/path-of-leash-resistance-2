class_name GegantBody
extends Node3D
## El Gegant for a film: the Festa's giant (GegantView), feet at the origin,
## front at -z, tipped and swayed by hand as he has no joints.

const ACTS: Array[String] = ["still", "stir", "lean", "march", "dance", "bow"]
const RATE := 1.5  # rad/s, a heavy head

var _figure: Node3D
var _time := 0.0
var _tip := 0.0
var _sway := 0.0
var _down := 0.0
var _bend := 0.0
var _nod := 0.0


func _init() -> void:
	var maker := GegantView.new()
	_figure = maker.build_giant()
	maker.free()
	add_child(_figure)


## Moves him into `what` (ACTS) over `delta` seconds.
func act(what: String, delta: float) -> void:
	_time += delta
	var tip := 0.0
	var sway := 0.0
	var down := 0.0
	var bend := 0.0
	var nod := 0.0
	match what:
		"stir":
			sway = sin(_time * 31.0) * 0.012
		"lean":
			bend = 0.5
			nod = 0.45
		"march":
			tip = -0.08
			sway = sin(_time * 6.3) * 0.09
		"dance":
			sway = sin(_time * 5.0) * 0.08
		"bow":
			down = 1.0
			bend = GegantView.BOW_BEND
			nod = GegantView.BOW_NOD
	_tip = move_toward(_tip, tip, delta * RATE)
	_sway = lerpf(_sway, sway, 1.0 - exp(-14.0 * delta))
	_down = move_toward(_down, down, delta * RATE * 0.6)
	_bend = move_toward(_bend, bend, delta * RATE)
	_nod = move_toward(_nod, nod, delta * RATE)
	GegantView.fold(_figure, _down, _bend, _nod)
	_figure.rotation = Vector3(_tip, 0.0, _sway)
