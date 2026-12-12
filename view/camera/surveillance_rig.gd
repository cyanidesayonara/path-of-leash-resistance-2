class_name SurveillanceRig
extends RefCounted
## The surveillance camera mode (docs/specs/camera.md, Surveillance;
## VISION.md question 8, option A, built to compare with the follow camera
## by playing): cameras mounted round the level at the layout's anchors of
## kind "camera" (their y is the mount height). The rig picks the one that
## sees the most of every pair from nearest, swivels it to follow them and
## zooms by field of view to fit them. It cuts to another only when that one
## is clearly better, never sooner than MIN_HOLD after the last cut, and
## never while a leash is wound round a pole or a human whirls: a cut then
## would turn the keys mid-wrap. Pure: no nodes, tested headless.

const KIND := "camera"
## How much better (in score) another camera must be to cut to it.
const SWITCH_MARGIN := 1.5
const MIN_HOLD := 2.0  # s between cuts
## Seen samples are worth this each; distance costs DIST_COST a meter.
const SEEN_SCORE := 1.0
const DIST_COST := 0.08  # per m
## Past this range a camera is a poor pick, however clear its view.
const RANGE := 30.0  # m
const RANGE_COST := 0.5  # per m past RANGE
const LOOK_HALF_LIFE := 0.25  # s, the swivel's ease
const FOV_HALF_LIFE := 0.6  # s, the zoom's ease
const FOV_MIN := 24.0  # deg
const FOV_MAX := 58.0  # deg
const FRAME_PAD := 2.5  # m round the group the zoom keeps in frame
## Wound past this many turns round a pole, no cut (CameraRig.POLE_WRAP_MIN).
const WRAP_HOLD := 0.5  # turns
## The distance the zoom assumes before a mount is picked.
const FOV_FALLBACK_DIST := 10.0  # m

## The mounts, sorted by anchor id.
var spots: Array[Vector3] = []
## The mount in use (index into spots), -1 with none.
var current := -1
var position := Vector3.ZERO
var look := Vector3.ZERO
var fov_deg := FOV_MAX
## Cuts so far (for tests and drive dumps).
var cuts := 0
var _held := 0.0


static func spots_of(layout: Layout) -> Array[Vector3]:
	var ids: Array[String] = []
	for id: String in layout.anchor_kinds:
		if layout.anchor_kinds[id] == KIND:
			ids.append(id)
	ids.sort()
	var out: Array[Vector3] = []
	for id in ids:
		out.append(layout.anchor(id))
	return out


func has_spots() -> bool:
	return not spots.is_empty()


## Picks the best mount at once and points it, with no ease: a session's
## start or a drive's shot.
func snap(world: SimWorld) -> void:
	if spots.is_empty() or world.dogs.is_empty():
		return
	var targets := _targets(world)
	var best := _best(targets, world.solids)
	if best != current:
		current = best
		_held = 0.0
	position = spots[current]
	look = _center(world)
	fov_deg = _fit_fov(world)


## One render frame: maybe cut, then swivel and zoom towards the pairs.
func step(world: SimWorld, dt: float) -> void:
	if spots.is_empty() or world.dogs.is_empty():
		return
	if current < 0:
		snap(world)
		return
	_held += dt
	if _held >= MIN_HOLD and not busy(world):
		var targets := _targets(world)
		var best := _best(targets, world.solids)
		if best != current:
			var gain := _score(best, targets, world.solids) - _score(current, targets, world.solids)
			if gain > SWITCH_MARGIN:
				current = best
				_held = 0.0
				cuts += 1
				position = spots[current]
				look = _center(world)
				fov_deg = _fit_fov(world)
				return
	position = spots[current]
	look = look.lerp(_center(world), 1.0 - pow(0.5, dt / LOOK_HALF_LIFE))
	fov_deg = lerpf(fov_deg, _fit_fov(world), 1.0 - pow(0.5, dt / FOV_HALF_LIFE))


## True while a cut would land mid-wrap: some leash wound round a pole, or
## some human whirling or flung.
static func busy(world: SimWorld) -> bool:
	for r in world.ropes:
		var wraps := maxf(absf(r.static_winding), absf(r.nearest_pole_coil) / TAU)
		if wraps > WRAP_HOLD:
			return true
	for w in world.whirls:
		if w.is_active():
			return true
	return false


static func _targets(world: SimWorld) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in world.dogs.size():
		if i < world.humans.size() and i < world.ropes.size():
			out.append_array(
				CameraRig.sample_points(world.dogs[i], world.humans[i], world.ropes[i])
			)
		else:
			out.append(world.dogs[i].position)
	return out


func _best(targets: Array[Vector3], solids: Array[Solid]) -> int:
	var best := 0
	var best_score := -INF
	for i in spots.size():
		var s := _score(i, targets, solids)
		if s > best_score:
			best = i
			best_score = s
	return best


## How well mount `i` sees `targets`: each sample not hidden by a solid the
## camera cannot fade, less its distance to them.
func _score(i: int, targets: Array[Vector3], solids: Array[Solid]) -> float:
	var at := spots[i]
	var seen := 0
	var mid := Vector3.ZERO
	for t in targets:
		mid += t
		if not CameraRig.occluded_by_solid(at, t, solids):
			seen += 1
	mid /= maxf(1.0, float(targets.size()))
	var d := at.distance_to(mid)
	return seen * SEEN_SCORE - d * DIST_COST - maxf(0.0, d - RANGE) * RANGE_COST


static func _center(world: SimWorld) -> Vector3:
	var sum := Vector3.ZERO
	var n := 0.0
	for d in world.dogs:
		sum += d.position * CameraRig.DOG_WEIGHT
		n += CameraRig.DOG_WEIGHT
	for h in world.humans:
		sum += h.position * CameraRig.HUMAN_WEIGHT
		n += CameraRig.HUMAN_WEIGHT
	return sum / n


## The field of view that fits every dog and human, padded, from the mount.
func _fit_fov(world: SimWorld) -> float:
	var c := _center(world)
	var radius := 0.0
	for d in world.dogs:
		radius = maxf(radius, d.position.distance_to(c))
	for h in world.humans:
		radius = maxf(radius, h.position.distance_to(c))
	var dist := maxf(1.0, spots[current].distance_to(c)) if current >= 0 else FOV_FALLBACK_DIST
	return clampf(rad_to_deg(2.0 * atan((radius + FRAME_PAD) / dist)), FOV_MIN, FOV_MAX)
