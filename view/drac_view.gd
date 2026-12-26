class_name DracView
extends Node3D
## El Drac as a boss (docs/specs/bosses.md): the mosaic salamander of Park
## Güell, off his plinth and as long as he likes, and what he is about to do
## drawn on the ground. Reads DracSim, never writes it. While he is about,
## the one on the stairs is not, and its plinth stands there empty.

const FOLLOW := 24.0  # 1/s, how closely he keeps to the sim
const JUMP := 3.0  # m, farther than this is not a walk
const STILL := 0.012  # m behind the sim, closer than this he is not walking
const WINDING := 1.55  # m, the arrows round his column
const PRINT := 0.13  # m
const GROW := 0.9  # s from a statue's size to his own
const WATER := Color("#8fd0e6")
const PRINTS := 60
## What he does in each state; in the others he walks.
const ACTS: Dictionary[DracSim.State, String] = {
	DracSim.State.WAKE: "stand",
	DracSim.State.AIM: "gulp",
	DracSim.State.SPRAY: "spit",
	DracSim.State.WET: "wet",
	DracSim.State.LIE: "lie",
	DracSim.State.SCENT: "sniff",
	DracSim.State.CHASE: "chase",
	DracSim.State.KNOT: "knot",
	DracSim.State.DOWN: "down",
	DracSim.State.REST: "stand",
	DracSim.State.HUG: "hug",
	DracSim.State.SLIP: "down",
	DracSim.State.NOSE: "nose",
}

## The one on the stairs, or null in a walk without one drawn.
var statue: Node3D
var _world: SimWorld
var _drac := DracBody.new()
var _jet := DracJet.new()
var _vfx: DogVfx
var _plinth: MeshInstance3D
var _up := true
var _line := PackedVector3Array()
var _lane: MeshInstance3D
var _lane_fill: MeshInstance3D
var _laps: MeshInstance3D
var _prints: MultiMesh
var _was := DracSim.State.WAKE


func bind(world: SimWorld, greybox: Node3D = null, vfx: DogVfx = null) -> void:
	_world = world
	_vfx = vfx
	add_child(_drac)
	add_child(_jet)
	var g: DracSim = world.boss
	_line = g.spine.duplicate()
	for s in world.solids:
		if s.kind.id == "dragon":
			if greybox != null:
				statue = greybox.get_node_or_null(s.id.validate_node_name())
			_plinth = _block(s)
	_lane = BossMarks.lane(self, DracSim.LANE_HALF, BossMarks.RING)
	_lane_fill = BossMarks.lane(self, DracSim.LANE_HALF, BossMarks.FILL)
	_laps = BossMarks.arrows(self, WINDING, BossMarks.DANCE)
	_prints = _dots()
	_stand_statue(false)


func _process(delta: float) -> void:
	if _world == null:
		return
	var g: DracSim = _world.boss
	_stand_statue(g.bronze)
	if g.bronze:
		return
	_pose(g, delta)
	_ground(g, delta)
	_was = g.state


## The statue or him, never both.
func _stand_statue(up: bool) -> void:
	if up == _up:
		return  # a film may have it off the stage
	_up = up
	if statue != null:
		statue.visible = up
	visible = not up


func _pose(g: DracSim, delta: float) -> void:
	# he shrinks into his statue again on the way home
	var full := 1.0
	if g.state == DracSim.State.SETTLED:
		full = DracBody.STATUE
	_drac.size = move_toward(_drac.size, full, delta * (1.0 - DracBody.STATUE) / GROW)
	var k := 1.0 - exp(-FOLLOW * delta)
	if _line[0].distance_to(g.spine[0]) > JUMP:
		_line = g.spine.duplicate()
	var moved := _line[0].distance_to(g.spine[0])
	for i in _line.size():
		_line[i] = _line[i].lerp(g.spine[i], k)
	# the node goes with him: his skin is only drawn where the node is seen
	_drac.position = _line[0]
	var line := _shorter(_line, _drac.size)
	for i in line.size():
		line[i] -= _drac.position
	_drac.lay(line, Vector3.INF if g.on_ground() else g.column() - _drac.position)
	var seen := _world.dogs[g.prey].position + Vector3.UP * 0.4 - _drac.position
	_drac.pose(_act(g, moved), delta, seen)
	_spit(g, delta)


func _act(g: DracSim, moved: float) -> String:
	if g.state == DracSim.State.PROWL and moved < STILL:
		return "stand"
	return ACTS.get(g.state, "walk")


## The water, and what it does where it lands.
func _spit(g: DracSim, delta: float) -> void:
	var on := g.state == DracSim.State.SPRAY
	var from := _drac.mouth()
	var to := from + g.facing * g.reach
	to.y = g.pos.y + (0.45 if g.covered else 0.05)
	_jet.play(on, from, to, delta)
	if _vfx == null:
		return
	if on:
		var back := -g.facing * (2.6 if g.covered else -0.6)
		_vfx.burst(to, 2, WATER, 2.2, 2.0, 0.1, 0.45, 5.0)
		_vfx.burst(to + back * 0.15, 1, Color.WHITE, 1.6, 1.4, 0.07, 0.4, 5.0)
	elif g.state == DracSim.State.WET and _was != g.state:
		_vfx.burst(from, 40, WATER, 3.0, 2.6, 0.12, 0.8, 5.0)
	elif g.state == DracSim.State.NOSE and _was == DracSim.State.SLIP:
		_vfx.burst(g.pos + Vector3.UP * 0.1, 26, Color("#cbbfa6"), 2.4, 1.6, 0.16, 0.7, 3.0)


func _ground(g: DracSim, delta: float) -> void:
	var y := g.pos.y + BossMarks.OFF_GROUND
	var aims := g.state in [DracSim.State.AIM, DracSim.State.SPRAY]
	var full := 1.0 if g.state == DracSim.State.SPRAY else maxf(0.02, g.warning())
	for m: MeshInstance3D in [_lane, _lane_fill]:
		m.visible = aims
		m.position = Vector3(g.mouth().x, y + (0.01 if m == _lane_fill else 0.0), g.mouth().z)
		m.rotation.y = -g.yaw
		m.scale = Vector3(maxf(0.02, g.reach * (full if m == _lane_fill else 1.0)), 1.0, 1.0)
	_laps.visible = g.state == DracSim.State.HUG
	_laps.position = Vector3(g.column().x, g.column().y + BossMarks.OFF_GROUND, g.column().z)
	_laps.rotation.y -= delta * 1.4
	var on := g.state in [DracSim.State.SCENT, DracSim.State.CHASE]
	var count := mini(g.scent.size(), PRINTS) if on else 0
	_prints.visible_instance_count = count
	for i in count:
		var p := g.scent[g.scent.size() - count + i]
		_prints.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(p.x, y, p.z)))


## The front of `line`, as long as he is at this size.
static func _shorter(line: PackedVector3Array, size: float) -> PackedVector3Array:
	if size >= 1.0:
		return line
	var out := PackedVector3Array()
	for k in line.size():
		var at := k * size
		var low := mini(floori(at), line.size() - 2)
		out.append(line[low].lerp(line[low + 1], at - low))
	return out


## Where she has been, which he can smell.
func _dots() -> MultiMesh:
	var dot := CylinderMesh.new()
	dot.top_radius = PRINT
	dot.bottom_radius = PRINT
	dot.height = 0.004
	dot.radial_segments = 12
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = dot
	mm.instance_count = PRINTS
	mm.visible_instance_count = 0
	var mat := SkinMesh.flat(BossMarks.DANCE)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(-Vector3.ONE * 500.0, Vector3.ONE * 1000.0)
	add_child(mi)
	return mm


## His plinth with nobody on it.
func _block(s: Solid) -> MeshInstance3D:
	var t := ToyMesh.new()
	var cache: Dictionary[String, Material] = {}
	GuellFurniture.dragon_block(t, s.half, cache)
	var mi := MeshInstance3D.new()
	mi.mesh = t.mesh()
	mi.position = s.center
	mi.rotation.y = -s.yaw
	add_child(mi)
	return mi
