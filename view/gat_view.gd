class_name GatView
extends Node3D
## El Gat as a boss (docs/specs/bosses.md): the bronze cat of the Raval, off
## his plinth, and what he is about to do drawn on the ground. Reads GatSim,
## never writes it. While he is about, the statue is not.

const FOLLOW := 22.0  # 1/s, how closely the body keeps to the sim
const JUMP := 4.0  # m, farther than this is not a walk
const PAW_DOWN := 0.22  # s the blow is seen for before he feels it
const SUNK := 0.04  # m, all there is of his plinth while he is off it
const PLINTH_RATE := 0.45  # m/s
const LAP_R := 1.0  # m, the arrows round his tail
const STILL := 0.02  # m behind the sim, closer than this he is not walking
## What he does in each state; in the others he walks.
const ACTS: Dictionary[GatSim.State, String] = {
	GatSim.State.WAKE: "stand",
	GatSim.State.SWAT: "aim",
	GatSim.State.SORE: "sore",
	GatSim.State.WARN: "lash",
	GatSim.State.SWEEP: "sweep",
	GatSim.State.CROUCH: "crouch",
	GatSim.State.DOWN: "down",
	GatSim.State.REST: "stand",
	GatSim.State.SULK: "sulk",
	GatSim.State.NOSE: "nose",
	GatSim.State.SETTLED: "statue",
}
const DUST := Color("#cbbfa6")

## The statue in the barri, or null in a walk without one drawn.
var statue: Node3D
var _world: SimWorld
var _cat := GatBody.new()
var _up := true
var _vfx: DogVfx
var _plinth: MeshInstance3D
var _ring: MeshInstance3D
var _fill: MeshInstance3D
var _swat: MeshInstance3D
var _swat_fill: MeshInstance3D
var _fan: MeshInstance3D
var _fan_fill: MeshInstance3D
var _laps: MeshInstance3D
var _was := GatSim.State.WAKE
var _blow := 0.0
var _yaw := 0.0
var _tall := BigCat.BASE


func bind(world: SimWorld, greybox: Node3D = null, vfx: DogVfx = null) -> void:
	_world = world
	_vfx = vfx
	add_child(_cat)
	_cat.position = world.boss.pos
	_yaw = _turned(world.boss)
	for s in world.solids:
		if s.kind.id == BigCat.KIND:
			if greybox != null:
				statue = greybox.get_node_or_null(s.id.validate_node_name())
			_plinth = _slab(Vector3(s.half.x * 2.0, 1.0, s.half.z * 2.0))
			_plinth.position = world.boss.pos
	_ring = BossMarks.disc(self, GatSim.POUNCE_R, BossMarks.RING)
	_fill = BossMarks.disc(self, GatSim.POUNCE_R, BossMarks.FILL)
	_swat = BossMarks.disc(self, GatSim.SWAT_R, BossMarks.RING)
	_swat_fill = BossMarks.disc(self, GatSim.SWAT_R, BossMarks.FILL)
	_fan = BossMarks.half_disc(self, GatSim.TAIL_R, BossMarks.RING)
	_fan_fill = BossMarks.half_disc(self, GatSim.TAIL_R, BossMarks.FILL)
	_laps = BossMarks.arrows(self, LAP_R, BossMarks.DANCE)
	_stand_statue(false)


func _process(delta: float) -> void:
	if _world == null:
		return
	var g: GatSim = _world.boss
	_stand_statue(g.bronze)
	if g.bronze:
		return
	_plinth_moves(g, delta)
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


## His plinth goes down with him off it, for nobody to walk into, and comes
## up under him when he is a statue again.
func _plinth_moves(g: GatSim, delta: float) -> void:
	var to := BigCat.BASE if g.state == GatSim.State.SETTLED else SUNK
	_tall = move_toward(_tall, to, PLINTH_RATE * delta)
	_plinth.scale.y = _tall
	_plinth.visible = true


## The body looks down -z; the sim's yaw turns from +x.
func _pose(g: GatSim, delta: float) -> void:
	var k := 1.0 - exp(-FOLLOW * delta)
	var on := smoothstep(3.0, 1.5, g.pos.distance_to(_plinth.position)) * _tall
	var goal := g.pos + Vector3.UP * (g.lift + on)
	if _cat.position.distance_to(goal) > JUMP:
		_cat.position = goal
	var moved := _cat.position.distance_to(goal)
	_cat.position = _cat.position.lerp(goal, k)
	_yaw = lerp_angle(_yaw, _turned(g), k)
	_cat.rotation.y = _yaw
	if g.state != _was and _was == GatSim.State.SWAT:
		_blow = PAW_DOWN
		_dust(g.mark, 10)
	elif g.state != _was and _was == GatSim.State.LEAP:
		_dust(g.mark, 26)
	_blow = maxf(0.0, _blow - delta)
	var dog := _world.dogs[g.prey].position + Vector3.UP * 0.5
	_cat.act(_act(g, moved), delta, g.warning(), _cat.transform.affine_inverse() * dog)


func _act(g: GatSim, moved: float) -> String:
	if _blow > 0.0:
		return "swat"
	if g.state == GatSim.State.WAKE and g.timer > GatSim.WAKE_TIME * 0.6:
		return "statue"
	if g.in_air():
		return "leap"
	if g.state == GatSim.State.PROWL and moved < STILL:
		return "stand"
	return ACTS.get(g.state, "walk")


func _ground(g: GatSim, delta: float) -> void:
	var at := Vector3(g.mark.x, g.pos.y + BossMarks.OFF_GROUND, g.mark.z)
	var full := maxf(0.02, g.warning())
	var pounces := g.state in [GatSim.State.CROUCH, GatSim.State.LEAP]
	_mark(_ring, _fill, pounces, at, 1.0 if g.state == GatSim.State.LEAP else full)
	_mark(_swat, _swat_fill, g.state == GatSim.State.SWAT, at, full)
	var sweeps := g.state == GatSim.State.SWEEP
	_mark(_fan, _fan_fill, sweeps or g.state == GatSim.State.WARN, at, 1.0 if sweeps else full)
	_fan.rotation.y = -g.yaw
	_fan_fill.rotation.y = -g.yaw
	_laps.visible = g.state == GatSim.State.SULK
	if _laps.visible:
		_laps.position = Vector3(g.tail().x, at.y, g.tail().z)
		_laps.rotation.y -= delta * 1.6


static func _mark(ring: Node3D, fill: Node3D, on: bool, at: Vector3, full: float) -> void:
	ring.visible = on
	fill.visible = on
	ring.position = at
	fill.position = at + Vector3.UP * 0.01
	fill.scale = Vector3(full, 1.0, full)


func _dust(at: Vector3, count: int) -> void:
	if _vfx != null:
		_vfx.burst(at + Vector3.UP * 0.1, count, DUST, 2.4, 1.6, 0.16, 0.7, 3.0)


static func _turned(b: BossSim) -> float:
	var g: GatSim = b
	return -g.yaw - PI * 0.5


func _slab(size: Vector3) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = BigCat.STONE
	mat.roughness = 0.6
	var mi := SkinMesh.part(self, box, mat)
	mi.scale.y = _tall
	return mi
