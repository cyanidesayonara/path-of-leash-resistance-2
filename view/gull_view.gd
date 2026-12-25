class_name GullView
extends Node3D
## La Gavina in grey box (docs/specs/bosses.md): a gull taller than your
## human, her shadow, and what she is about to do drawn on the sand. Reads
## GullSim, never writes it.

const FOLLOW := 24.0  # 1/s, how closely the body keeps to the sim
const JUMP := 4.0  # m, farther than this is not a flight
const OFF_SAND := 0.03  # m
const ACTS: Dictionary[GullSim.State, String] = {
	GullSim.State.BEAT: "beat",
	GullSim.State.LIFT: "beat",
	GullSim.State.DOWN: "down",
	GullSim.State.DIVE: "dive",
	GullSim.State.WARN: "wings",
}
## The same, once she is on the ground.
const GROUNDED: Dictionary[GullSim.State, String] = {
	GullSim.State.WINDED: "winded",
	GullSim.State.SPENT: "one_leg",
}

var _world: SimWorld
var _body := GullBody.new()
var _ring: MeshInstance3D
var _fill: MeshInstance3D
var _wind: MeshInstance3D
var _shade: MeshInstance3D
var _yaw := 0.0


func bind(world: SimWorld) -> void:
	_world = world
	add_child(_body)
	if world.boss == null:
		return
	_ring = BossMarks.disc(self, GullSim.RING, BossMarks.RING)
	_fill = BossMarks.disc(self, GullSim.RING, BossMarks.FILL)
	_shade = BossMarks.disc(self, 0.9, BossMarks.SHADE)
	_wind = _wedge()
	_body.position = world.boss.pos


func _process(delta: float) -> void:
	if _world == null or _world.boss == null:
		return
	var g: GullSim = _world.boss
	var k := 1.0 - exp(-FOLLOW * delta)
	if _body.position.distance_to(g.pos) > JUMP:
		_body.position = g.pos
	_body.position = _body.position.lerp(g.pos, k)
	_yaw = lerp_angle(_yaw, atan2(-g.facing.x, -g.facing.z), k * 0.5)
	_body.rotation.y = _yaw
	_body.act(_act_of(g), delta)
	_ground(g)


## What she does with herself, for what the sim has her doing.
func _act_of(g: GullSim) -> String:
	if ACTS.has(g.state):
		return ACTS[g.state]
	if _body.position.y > g.ring.y + 0.6:
		return "fly"
	return GROUNDED.get(g.state, "stand")


func _ground(g: GullSim) -> void:
	var on := Vector3(g.ring.x, g.ring.y + OFF_SAND, g.ring.z)
	var marks := g.state in [GullSim.State.MARK, GullSim.State.GRAB, GullSim.State.DIVE]
	_ring.visible = marks
	_fill.visible = marks
	_ring.position = on
	_fill.position = on + Vector3.UP * 0.01
	var full := 1.0 if g.state == GullSim.State.DIVE else maxf(g.warning(), 0.02)
	_fill.scale = Vector3(full, 1.0, full)
	_wind.visible = g.state == GullSim.State.WARN or g.state == GullSim.State.BEAT
	_wind.position = on
	var gust := 1.0 if g.state == GullSim.State.BEAT else maxf(g.warning(), 0.02)
	_wind.scale = Vector3(gust, 1.0, gust)
	_shade.position = Vector3(_body.position.x, on.y + 0.005, _body.position.z)
	_shade.visible = g.state != GullSim.State.SPENT and g.state != GullSim.State.SETTLED


## The ground her wings blow over (GullSim._in_wind).
func _wedge() -> MeshInstance3D:
	var far := GullSim.BEAT_REACH
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector2] = [
		Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(far, far), Vector2(-far, far)
	]
	pts.append(Vector2(-1, 1))
	for i in range(1, pts.size() - 1):
		for p: Vector2 in [pts[0], pts[i], pts[i + 1]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x, 0.0, p.y))
	return BossMarks.mark(self, st.commit(), BossMarks.RING)
