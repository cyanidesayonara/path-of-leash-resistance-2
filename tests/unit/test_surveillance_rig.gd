extends TestCase
## The surveillance camera mode (SurveillanceRig, docs/specs/camera.md,
## Surveillance): it reads the plaza's mounts, picks one that sees the pair,
## holds a pick for MIN_HOLD, never cuts while a leash is wound, and cuts
## when another mount is clearly better.

const PLAZA := "res://data/layouts/placa_del_sol.json"
const DT := 1.0 / 60.0
const NE := Vector3(50.0, 0.15, 16.0)  # coord-ok: open paving by the terrace
const SW := Vector3(12.0, 0.15, 33.0)  # coord-ok: open paving by the south-west lamp


func _setup() -> Array:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var world := SimWorld.new(1, 1, lay)
	var rig := SurveillanceRig.new()
	rig.spots = SurveillanceRig.spots_of(lay)
	return [world, rig]


func _put(world: SimWorld, at: Vector3) -> void:
	world.dogs[0].position = at
	world.humans[0].position = at + Vector3(-2.0, 0.0, 0.0)
	world.reset_leash(0)


func _run(world: SimWorld, rig: SurveillanceRig, seconds: float) -> void:
	for _i in int(seconds / DT):
		rig.step(world, DT)


func test_reads_the_plaza_mounts() -> void:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	check_eq(SurveillanceRig.spots_of(lay).size(), 6, "six mounts on the plaza")
	var street := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	check(SurveillanceRig.spots_of(street).is_empty(), "none on the test street")


func test_picks_a_near_mount_that_sees_the_pair() -> void:
	var s := _setup()
	var world: SimWorld = s[0]
	var rig: SurveillanceRig = s[1]
	_put(world, NE)
	rig.snap(world)
	check(rig.current >= 0, "a mount is picked")
	check(rig.position.distance_to(NE) < SurveillanceRig.RANGE, "within range")
	for p in CameraRig.sample_points(world.dogs[0], world.humans[0], world.ropes[0]):
		check(not CameraRig.occluded_by_solid(rig.position, p, world.solids), "sees %s" % p)
	check(rig.fov_deg >= SurveillanceRig.FOV_MIN and rig.fov_deg <= SurveillanceRig.FOV_MAX, "fov")


func test_holds_then_cuts_when_another_is_clearly_better() -> void:
	var s := _setup()
	var world: SimWorld = s[0]
	var rig: SurveillanceRig = s[1]
	_put(world, NE)
	rig.snap(world)
	var first := rig.current
	_put(world, SW)
	_run(world, rig, SurveillanceRig.MIN_HOLD * 0.5)
	check_eq(rig.current, first, "no cut inside MIN_HOLD")
	_run(world, rig, SurveillanceRig.MIN_HOLD)
	check(rig.current != first, "cut to a better mount after MIN_HOLD")
	check_eq(rig.cuts, 1, "exactly one cut")


func test_never_cuts_while_wound() -> void:
	var s := _setup()
	var world: SimWorld = s[0]
	var rig: SurveillanceRig = s[1]
	_put(world, NE)
	rig.snap(world)
	var first := rig.current
	_put(world, SW)
	world.ropes[0].static_winding = 1.0
	check(SurveillanceRig.busy(world), "a wound leash is busy")
	_run(world, rig, SurveillanceRig.MIN_HOLD * 3.0)
	check_eq(rig.current, first, "no cut while wound")
	world.ropes[0].static_winding = 0.0
	world.ropes[0].nearest_pole_coil = 0.0
	_run(world, rig, 0.5)
	check(rig.current != first, "cuts once unwound")
