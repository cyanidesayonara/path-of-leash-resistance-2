class_name GegantBossView
extends Node3D
## El Gegant as a boss (docs/specs/bosses.md): the Festa's giant, off his
## carrier's shoulders, and what he is about to do drawn on the ground. Reads
## GegantBossSim, never writes it.

const FOLLOW := 22.0  # 1/s, how closely the body keeps to the sim
const JUMP := 4.0  # m, farther than this is not a walk
const FALL := 1.35  # rad, flat on his face
const BOW_RATE := 2.6  # 1/s, down into a bow and up again
const RINGS_R := 2.6  # m, the arrows round the dance

var _world: SimWorld
var _maker := GegantView.new()
var _giant: Node3D
var _lane: MeshInstance3D
var _lane_fill: MeshInstance3D
var _ring: MeshInstance3D
var _fill: MeshInstance3D
var _floor: MeshInstance3D
var _ahead: MeshInstance3D
var _back: MeshInstance3D
var _time := 0.0
var _yaw := 0.0
var _tip := 0.0
var _bow := 0.0


func bind(world: SimWorld) -> void:
	_world = world
	add_child(_maker)
	_giant = _maker.build_giant()
	add_child(_giant)
	_giant.position = world.boss.pos
	_lane = BossMarks.lane(self, GegantBossSim.LANE, BossMarks.RING)
	_lane_fill = BossMarks.lane(self, GegantBossSim.LANE, BossMarks.FILL)
	_ring = BossMarks.disc(self, GegantBossSim.TWIRL_R, BossMarks.RING)
	_fill = BossMarks.disc(self, GegantBossSim.TWIRL_R, BossMarks.FILL)
	_floor = BossMarks.disc(self, GegantBossSim.DANCE_HEM, BossMarks.DANCE)
	_ahead = BossMarks.arrows(self, RINGS_R, BossMarks.DANCE)
	_back = BossMarks.arrows(self, RINGS_R, BossMarks.DANCE)
	_back.scale.z = -1.0


func _process(delta: float) -> void:
	if _world == null:
		return
	var g: GegantBossSim = _world.boss
	_time += delta
	var k := 1.0 - exp(-FOLLOW * delta)
	if _giant.position.distance_to(g.pos) > JUMP:
		_giant.position = g.pos
	_giant.position = _giant.position.lerp(g.pos, k)
	_pose(g, delta, k)
	_ground(g, delta)


## The figure looks down -z; the sim's yaw turns from +x.
func _pose(g: GegantBossSim, delta: float, k: float) -> void:
	_yaw = lerp_angle(_yaw, -g.yaw - PI * 0.5, k)
	var tip := 0.0
	var bow := 0.0
	var sway := sin(_time * 1.7) * 0.035
	match g.state:
		GegantBossSim.State.DOWN:
			tip = -FALL
		GegantBossSim.State.CHARGE:
			tip = -0.3
			sway = sin(_time * 16.0) * 0.07
		GegantBossSim.State.AIM:
			tip = 0.18 * g.warning()
		GegantBossSim.State.ASK:
			tip = -0.35 * sin(g.warning() * PI)
		GegantBossSim.State.DIZZY, GegantBossSim.State.SPENT:
			tip = cos(_time * 3.6) * 0.14
			sway = sin(_time * 3.6) * 0.14
		GegantBossSim.State.DANCE:
			sway = sin(_time * 5.0) * 0.07 * (1.0 + maxf(0.0, g.lead) * 3.0)
		GegantBossSim.State.BOW, GegantBossSim.State.SETTLED:
			bow = 1.0
	_tip = move_toward(_tip, tip, delta * (6.0 if g.state == GegantBossSim.State.DOWN else 3.2))
	_giant.rotation = Vector3(_tip, _yaw, sway)
	_bow = move_toward(_bow, bow, delta * BOW_RATE)
	GegantView.fold(_giant, _bow, _bow * GegantView.BOW_BEND, _bow * GegantView.BOW_NOD)
	var warns := g.warning() > 0.0 and g.state != GegantBossSim.State.ASK
	_maker.skirt_mat.albedo_color = GegantView.WARN_COLOR if warns else Color.WHITE


func _ground(g: GegantBossSim, delta: float) -> void:
	var y := g.pos.y + BossMarks.OFF_GROUND
	var at := Vector3(g.pos.x, y, g.pos.z)
	var aims := g.state == GegantBossSim.State.AIM
	_lane.visible = aims or g.state == GegantBossSim.State.CHARGE
	_lane_fill.visible = aims
	if aims:
		var run := Vector2(g.mark.x - g.pos.x, g.mark.z - g.pos.z)
		for m: MeshInstance3D in [_lane, _lane_fill]:
			m.position = at
			m.rotation.y = -run.angle()
		_lane.scale.x = run.length()
		_lane_fill.scale.x = maxf(0.02, run.length() * g.warning())
		_lane_fill.position.y += 0.01
	var twirls := g.state == GegantBossSim.State.TWIRL
	_ring.visible = twirls or g.state == GegantBossSim.State.WARN
	_fill.visible = _ring.visible
	_ring.position = at
	_fill.position = at + Vector3.UP * 0.01
	var full := 1.0 if twirls else maxf(0.02, g.warning())
	_fill.scale = Vector3(full, 1.0, full)
	var dances := g.state == GegantBossSim.State.DANCE
	_floor.visible = dances or g.state == GegantBossSim.State.ASK
	_floor.position = at
	_ahead.visible = dances and g.spin > 0.0
	_back.visible = dances and g.spin < 0.0
	for m: MeshInstance3D in [_ahead, _back]:
		m.position = at + Vector3.UP * 0.01
		m.rotation.y -= g.spin * GegantBossSim.DANCE_OMEGA * delta
