class_name FollowCamera
extends Camera3D
## Node wrapper over CameraRig (docs/specs/camera.md): applies the pure rig's
## transform to this Camera3D, plus fixed placement for Drive shots, and
## the zoomed-out Overview blended over it (V). In surveillance mode the
## pose is SurveillanceRig's, from the layout's camera mounts; without
## mounts that mode draws as follow.

const OFFSET := Vector3(0.0, 11.0, 8.0)  # m, default offset for fixed Drive camera
const EASE := 4.0  # 1/s

var rig := CameraRig.new()
var overview := Overview.new()
var surveillance := SurveillanceRig.new()
var sight := SightLook.new()
## The camera of a chase, in place of play's; null without one.
var chase: ChaseRig
var _target := Vector3.ZERO
var _solids: Array[Solid] = []
var _bounds := Rect2()
var _front := 0.0
var _from_yaw := 0.0
var _ground_y := 0.0


## What the overview frames: the barri's ground (x and z) and `front` m before
## it for its name, from the side `from_yaw` faces: mountain up and sea down,
## as Barcelona draws its maps, whichever way play was looking.
func frame_overview(bounds: Rect2, ground_y: float, front := 0.0, from_yaw := 0.0) -> void:
	_from_yaw = from_yaw
	_bounds = bounds
	_front = front
	_ground_y = ground_y


## Zooms out to the overview, or back in to play; `snap` arrives at once.
func set_overview(on: bool, snap := false) -> void:
	overview.set_on(on, _from_yaw)
	if snap:
		overview.snap()


## V: zooms out, or back in.
func toggle_overview() -> void:
	overview.toggle(_from_yaw)


func set_mode(m: CameraRig.Mode) -> void:
	rig.set_mode(m)
	surveillance.current = -1  # a fresh pick when it is next drawn
	fov = rig.fov_deg


func cycle_mode() -> String:
	set_mode(CameraRig.next_mode(rig.mode))
	return CameraRig.mode_name(rig.mode)


## The spots of `layout`: where the surveillance cameras hang, what is worth
## a look, and any layout-driven side_lock camera profile.
func bind_layout(layout: Layout) -> void:
	surveillance.spots = SurveillanceRig.spots_of(layout)
	surveillance.current = -1
	sight.bind(layout)
	rig.configure_side_lock(layout.camera_spec)
	fov = rig.fov_deg


## Whether the look button turns this camera.
func can_look() -> bool:
	return _handed() and not _surveilling()


func snap_world(world: SimWorld) -> void:
	rig.snap_world(world)
	chase = ChaseRig.new() if world.boss is SweeperSim else null
	if chase != null:
		chase.snap(world)
	if _surveilling():
		surveillance.snap(world)
	overview.snap()
	_solids = world.solids
	_apply_rig()


func follow_world(world: SimWorld, dt: float) -> void:
	var hz: Array[Vector4] = []
	if world.hazards != null:
		hz = world.hazards.for_camera(world.dogs, world.humans)
	if world.boss != null:
		hz.append_array(world.boss.for_camera())
	if world.pests != null:
		hz.append_array(world.pests.for_camera())
	rig.step_world(world, dt, hz)
	if chase != null:
		chase.step(world, dt)
	if _surveilling():
		surveillance.step(world, dt)
	overview.step(dt)
	sight.step(world, rig.pivot, dt)
	_solids = world.solids
	_apply_rig()


## A fixed view: look at `target` from `target + offset`.
func place(target: Vector3, offset: Vector3) -> void:
	_target = target
	position = target + offset
	look_at(target, Vector3.UP)


func follow(target: Vector3, dt: float) -> void:
	_target = _target.lerp(target, 1.0 - exp(-EASE * dt))
	position = _target + OFFSET
	look_at(_target, Vector3.UP)


func _surveilling() -> bool:
	return rig.mode == CameraRig.Mode.SURVEILLANCE and surveillance.has_spots()


## Where it is and looks, zoomed all the way out.
func zoomed_out() -> Array[Vector3]:
	var picture := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2.ZERO
	var aspect := picture.x / picture.y if picture.y > 0.0 else Overview.ASPECT
	return Overview.pose(_bounds, _ground_y, overview.yaw, rig.fov_deg, _front, aspect)


func _apply_rig() -> void:
	fov = rig.fov_deg
	var at := rig.position
	var look := rig.look_point()
	if _surveilling() and surveillance.current >= 0:
		fov = surveillance.fov_deg
		at = surveillance.position
		look = surveillance.look
	if chase != null:
		fov = ChaseRig.FOV
		at = chase.position
		look = chase.look
	var turned := sight.eased()
	if turned > 0.0 and can_look():
		var to := sight.pose(rig.pivot, _solids)
		var over := Overview.swing(at - look, to[0] - to[1], turned)
		look = look.lerp(to[1], turned)
		at = look + over
	var e := overview.eased()
	if e > 0.0 and _bounds.has_area():
		var zoomed := zoomed_out()
		var arm := Overview.swing(at - look, zoomed[0] - zoomed[1], e)
		look = look.lerp(zoomed[1], e)
		at = look + arm
	position = at
	if at.distance_squared_to(look) > 1e-4:
		basis = Basis.looking_at(look - at, Vector3.UP)


## The player zooms by `notches` of the wheel (positive out), turns and
## tilts the camera by a right drag of `px` pixels, or holds a stick or the
## turn keys at `rate` (CameraHand). The side-on and surveillance cameras
## take none of it (unseen there, it would show on return); the overview
## draws without it.
func zoom_by(notches: float) -> void:
	if _handed():
		rig.hand.wheel(notches)


func drag(px: Vector2) -> void:
	if _handed():
		rig.hand.drag(px, rig.pitch_deg)


func hold(rate: Vector2, dt: float) -> void:
	if _handed():
		rig.hand.hold(rate, rig.pitch_deg, dt)


func _handed() -> bool:
	if chase != null:
		return false
	return rig.mode != CameraRig.Mode.SIDE and rig.mode != CameraRig.Mode.SURVEILLANCE


## The yaw the keys and stick turn by (rad, as CameraRig.yaw): the side this
## camera looks from as drawn, so up on the keys is up on screen in the
## overview too, where play's yaw keeps turning out of sight.
func control_yaw() -> float:
	# Forward and up lean the same way over the ground, so their sum keeps a
	# level part from looking straight ahead to looking straight down.
	var h := basis.y - basis.z
	if Vector2(h.x, h.z).length_squared() < 1e-8:
		return rig.yaw
	return atan2(-h.x, -h.z)


## A player's keys or stick (`raw`, screen-relative) as a world move, through
## their held `frame`, by this camera's `control_yaw`.
func steer(frame: ControlFrame, raw: Vector2, dt: float) -> Vector2:
	if chase != null:
		frame.reset(control_yaw())  # toward the camera is onward, corners too
	return frame.to_world(raw, control_yaw(), dt)
