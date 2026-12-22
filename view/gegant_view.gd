class_name GegantView
extends Node3D
## The festival giant (El Gegant), a papier-mache king on a carrier's
## shoulders, and the rosette he drops (docs/specs/festa-de-gracia.md).
## Reads GegantSim, never writes it.

const ROSETTE_COLOR := Color("#f15bb5")
const SWAY := 0.035  # rad, side to side as he is carried
const STEP := 0.16  # m, how far his carrier's feet show under the hem
const PACE := 5.2  # rad/s

var _world: SimWorld
var _giant: GegantFigure
var _rosette: Node3D
var _prev_pos := Vector3.ZERO
var _prev_yaw := 0.0
var _time := 0.0
var _shoes: Array[MeshInstance3D] = []


func bind(world: SimWorld) -> void:
	_world = world
	if world.gegant == null:
		return
	_giant = GegantFigure.new()
	add_child(_giant)
	# somebody is in there, and in espadrilles
	for side: float in [-1.0, 1.0]:
		var rope := SkinMesh.flat(Color("#d9c08c"), 0.95)
		_shoes.append(
			Carved.ball(_giant, Vector3(0.065, 0.05, 0.15), Vector3(side * 0.17, 0.045, 0.0), rope)
		)
	_rosette = _build_rosette()
	_rosette.visible = false
	add_child(_rosette)
	before_step()


func before_step() -> void:
	if _world == null or _world.gegant == null:
		return
	_prev_pos = _world.gegant.pos
	_prev_yaw = _world.gegant.yaw


func draw(alpha: float, dt := SimClock.DT) -> void:
	if _world == null or _world.gegant == null or _giant == null:
		return
	var g := _world.gegant
	_giant.position = _prev_pos.lerp(g.pos, alpha)
	_giant.rotation.y = lerpf(_prev_yaw, g.yaw, alpha)
	_time += dt
	_giant.rotation.z = sin(_time * 1.7) * SWAY
	_giant.warn(g.state == GegantSim.State.WARN)
	for i in 2:
		_shoes[i].position.z = -0.82 + STEP * sin(_time * PACE + PI * i)
	_rosette.visible = g.rosette_active
	if g.rosette_active:
		_rosette.position = g.rosette_pos + Vector3(0.0, 0.14, 0.0)


## A paper rosette: two rows of petals, a gold button and two ribbon ends.
func _build_rosette() -> Node3D:
	var out := Node3D.new()
	var pink := SkinMesh.flat(ROSETTE_COLOR, 0.7)
	var pale := SkinMesh.flat(ROSETTE_COLOR.lightened(0.35), 0.7)
	for i in 14:
		var a := TAU * i / 14.0
		var way := Vector3(sin(a), 0.0, cos(a))
		var petal := Carved.ball(out, Vector3(0.062, 0.022, 0.11), way * 0.22, pink)
		petal.rotation = Vector3(0.25, a, 0.0)
		if i % 2 == 0:
			var inner := Carved.ball(
				out, Vector3(0.06, 0.022, 0.08), way * 0.12 + Vector3.UP * 0.035, pale
			)
			inner.rotation = Vector3(0.35, a, 0.0)
	var gold := SkinMesh.flat(GegantFigure.GOLD, 0.35)
	Carved.ball(out, Vector3(0.07, 0.035, 0.07), Vector3.UP * 0.06, gold)
	for side: float in [-1.0, 1.0]:
		var end := Vector3(side * 0.13, -0.1, 0.52)
		var ribbon := Carved.limb(out, Vector3(side * 0.04, -0.03, 0.1), end, 0.055, 0.065, pink)
		ribbon.scale.y = 0.16
	Carved.weld(out)
	return out
