class_name FilmStage
extends RefCounted
## A place in the walk's own world for a film to play
## (docs/specs/cutscenes.md, On location): the barri as it stands, in its own
## light, with the walk's cast out of the picture until the film is over.

var at := Vector3.ZERO
## The dog who plays the film's first dog: whoever is on the leash.
var breed := "mutt"
var _off: Array[Node3D] = []
var _shown: Array[Node3D] = []
var _lens := TiltShiftLens.new()
var _effect: TiltShiftEffect


## A stage at `where`, with `off` hidden while the film plays.
static func of(where: Vector3, dog: String, off: Array[Node3D]) -> FilmStage:
	var s := FilmStage.new()
	s.at = where
	s.breed = dog
	s._off = off
	return s


func clear() -> void:
	for n in _off:
		if n != null and n.visible:
			_shown.append(n)
			n.visible = false


func give_back() -> void:
	for n in _shown:
		if is_instance_valid(n):
			n.visible = true
	_shown.clear()


## The lens on the film's camera alone: the walk's own stays off.
func lens_for_film() -> Compositor:
	_effect = TiltShiftEffect.new()
	var comp := Compositor.new()
	comp.compositor_effects = [_effect]
	return comp


## Frames the lens round `sharp`, points on the stage.
func focus(camera: Camera3D, sharp: Array[Vector3], share: float) -> void:
	if _effect == null:
		return
	var to_view := camera.transform.affine_inverse()
	var points := PackedVector2Array()
	var half := tan(deg_to_rad(camera.fov) * 0.5)
	for p in sharp:
		var v := to_view * p
		if -v.z > camera.near:
			points.append(Vector2(v.y / (-v.z * half), -v.z))
	_lens.frame(points, TiltShiftLens.Setting.FULL, share)
	_effect.show_lens(_lens)
