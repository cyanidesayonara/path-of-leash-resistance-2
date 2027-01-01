class_name InView
extends RefCounted
## Who of a crowd a camera may see: a MultiMesh is drawn whole or not at all, so what is
## behind everybody's back is left out of it by hand (CrowdView, RiderView). A cone round
## the picture, and roomy: a shadow falls into it from outside, and the camera moves
## after this is asked.

const EYES := &"second_eye"  # the group of a split screen's other camera
const ROOM := 4.0  # m round the picture
const SHADOWS := 45.0  # m, farther off nobody casts one, seen from play

var _from := PackedVector3Array()
var _ahead := PackedVector3Array()
var _wide := PackedFloat32Array()  # tangent of half the picture, corner to corner
var _shadows := PackedFloat32Array()


## What the cameras of `node` see; everything, where there is none.
static func of(node: Node3D) -> InView:
	var out := InView.new()
	if not node.is_inside_tree():
		return out
	var view := node.get_viewport()
	var cams: Array[Node] = [view.get_camera_3d()]
	cams.append_array(node.get_tree().get_nodes_in_group(EYES))
	var size := view.get_visible_rect().size
	var shape := size.x / maxf(size.y, 1.0)
	for cam: Camera3D in cams:
		if cam == null or cam.projection != Camera3D.PROJECTION_PERSPECTIVE:
			out._from.clear()
			return out
		out._from.append(cam.global_position)
		out._ahead.append(-cam.global_basis.z)
		out._wide.append(tan(deg_to_rad(cam.fov) * 0.5) * sqrt(1.0 + shape * shape))
		out._shadows.append(maxf(SHADOWS, cam.global_position.y * 2.0))
	return out


func sees(p: Vector3) -> bool:
	for i in _from.size():
		var to := p - _from[i]
		var deep := to.dot(_ahead[i])
		var most := deep * _wide[i] + ROOM
		if deep > -ROOM and to.length_squared() - deep * deep < most * most:
			return true
	return _from.is_empty()


## Whether anybody would notice the shadow of somebody at `p`.
func shades(p: Vector3) -> bool:
	for i in _from.size():
		if p.distance_squared_to(_from[i]) < _shadows[i] * _shadows[i]:
			return true
	return _from.is_empty()
