class_name CastellersView
extends Node3D
## Renders the Castellers human tower (CastellersSim): a burgundy-shirted pinya
## base, three rising tiers, the red-helmeted enxaneta raising one hand at the
## summit, wobble sway, and a crisp "Aleta!" / "Equilibri!" callout.

const ADULT := 1.1  # over the crowd's size
const CHILD := 0.72
const TIER_H := 1.25  # m per tier: shoulder height
const ARMS_UP := 2.5  # rad, to hold whoever stands on the shoulders
const ALETA := Vector2(0.4, 2.9)  # the enxaneta: one hand up, the other not

var _world: SimWorld
var _tower: Node3D
var _tiers: Array[Node3D] = []
var _enxaneta: Node3D
var _callout: Label3D
var _t := 0.0


func bind(world: SimWorld) -> void:
	_world = world
	if world.castellers == null:
		return
	var c := world.castellers
	position = c.origin
	# Circular pinya base (8 castellers ringed together)
	add_child(_ring(8, 1.15, 0.0, 0))
	# Swaying upper tower container
	_tower = Node3D.new()
	add_child(_tower)
	# Three rising tiers (3, 2, 1 castellers), each over the gaps of the last
	_tiers = [_ring(3, 0.55, 0.0, 8), _ring(2, 0.34, PI * 0.5, 11), _ring(1, 0.0, 0.0, 13)]
	for tier in _tiers:
		_tower.add_child(tier)
	# Little enxaneta at the summit with red helmet
	_enxaneta = _ring(1, 0.0, 0.0, 14, true)
	_enxaneta.scale = Vector3.ONE * CHILD
	_tower.add_child(_enxaneta)
	# Callout label above the summit
	_callout = Label3D.new()
	_callout.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_callout.font_size = 34
	_callout.outline_size = 8
	_callout.pixel_size = 0.016
	_callout.modulate = Color("#ffb020")
	_callout.outline_modulate = Color("#14203d")
	_callout.position = Vector3(0.0, 6.4, 0.0)
	_callout.visible = false
	add_child(_callout)


func draw(dt: float) -> void:
	if _world == null or _world.castellers == null or _tower == null:
		return
	_t += dt
	var c := _world.castellers
	var sway := sin(_t * 6.5) * (0.04 + c.wobble * 0.24) * c.progress
	_tower.rotation.z = sway
	for i in _tiers.size():
		var thresh := float(i) / 3.0
		var local := clampf((c.progress - thresh) * 3.0, 0.0, 1.0)
		_tiers[i].visible = local > 0.02
		_tiers[i].position.y = 0.6 + float(i) * TIER_H * local
		_tiers[i].scale = Vector3.ONE * (0.4 + 0.6 * local)
	var top_local := clampf((c.progress - 0.85) / 0.15, 0.0, 1.0)
	_enxaneta.visible = top_local > 0.05
	_enxaneta.position.y = 0.6 + 3.0 * TIER_H * c.progress + 0.35 * top_local
	if c.wobble > 0.2:
		_callout.text = "Whoa! Hold steady!"
		_callout.visible = true
	elif c.phase == CastellersSim.Phase.CROWN:
		_callout.text = "Aleta! (Hold Shift for Equilibri!)"
		_callout.visible = true
	else:
		_callout.visible = false


## `count` castellers in a ring facing its middle, arms up to hold whoever
## stands on their shoulders: the crowd's bodies in the colla's clothes. The
## enxaneta has a helmet on and one hand raised, the aleta.
static func _ring(count: int, radius: float, turned: float, first: int, child := false) -> Node3D:
	var out := Node3D.new()
	var mat := CrowdBodies.material(false)
	mat.set_shader_parameter("colla", true)
	mat.set_shader_parameter("helmet", child)
	mat.set_shader_parameter("lift", ALETA if child else Vector2(ARMS_UP, ARMS_UP))
	for shade: bool in [false, true]:
		var mesh := CrowdBodies.shade_mesh(false) if shade else CrowdBodies.person_mesh()
		var mm := CrowdBodies.multimesh(mesh, count)
		for i in count:
			var ang := turned + float(i) * TAU / float(count)
			var at := Vector3(cos(ang), 0.0, sin(ang)) * radius
			var facing := Basis(Vector3.UP, PI * 0.5 - ang if radius > 0.0 else 0.0)
			var who := first + i
			var size := Vector3.ONE if child else CrowdBodies.build(who, false) * ADULT
			mm.set_instance_transform(i, Transform3D(facing.scaled_local(size), at))
			var hair := CrowdBodies.Feature.SHORT_HAIR if who % 3 else CrowdBodies.Feature.BUN
			var mask := 1 << hair
			if child:
				mask = 1 << CrowdBodies.Feature.CAP
			var clothes := CrowdBodies.seed_of(who, false)
			mm.set_instance_custom_data(i, CrowdBodies.pack(clothes, mask, 0.0, 0.0))
		var bodies := CrowdBodies.drawn(mm, shade)
		bodies.material_override = mat
		out.add_child(bodies)
	return out
