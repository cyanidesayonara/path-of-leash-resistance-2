class_name LeashLettersView
extends Node3D
## Floating golden spinning L-E-A-S-H letters in the world (LeashLettersSim).
## Pure view; never writes sim state.

const HOVER_Y := 1.05  # m above anchor ground
const BOB_AMP := 0.14  # m vertical float
const BOB_SPEED := 2.6  # rad/s
const SPIN_SPEED := 1.8  # rad/s
const POP_TIME := 0.35  # s pop-and-shrink animation when grabbed
const GOLD := Color("#ffd166")
const OUTLINE := Color("#12151f")

var _world: SimWorld
var _nodes: Array[Node3D] = []
var _rings: Array[MeshInstance3D] = []
var _pop := PackedFloat32Array()
var _t := 0.0


static func open(parent: Node, world: SimWorld) -> LeashLettersView:
	if world == null or world.letters == null or world.letters.spots.is_empty():
		return null
	var v := LeashLettersView.new()
	parent.add_child(v)
	v.bind(world)
	return v


func bind(world: SimWorld) -> void:
	_world = world
	var mat := StandardMaterial3D.new()
	mat.albedo_color = GOLD
	mat.emission_enabled = true
	mat.emission = GOLD
	mat.emission_energy_multiplier = 0.65
	mat.metallic = 0.55
	mat.roughness = 0.25
	var torus := TorusMesh.new()
	torus.inner_radius = 0.38
	torus.outer_radius = 0.48
	for k in world.letters.spots.size():
		var root := Node3D.new()
		root.position = world.letters.spots[k] + Vector3.UP * HOVER_Y
		add_child(root)
		var ring := MeshInstance3D.new()
		ring.mesh = torus
		ring.material_override = mat
		ring.rotation.x = PI * 0.5
		root.add_child(ring)
		var lbl := Label3D.new()
		lbl.text = world.letters.glyphs[k]
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 112
		lbl.outline_size = 24
		lbl.pixel_size = 0.008
		lbl.modulate = GOLD
		lbl.outline_modulate = OUTLINE
		root.add_child(lbl)
		_nodes.append(root)
		_rings.append(ring)
		_pop.append(-1.0)


func _process(delta: float) -> void:
	if _world == null or _world.letters == null:
		return
	_t += delta
	var sim := _world.letters
	for k in _nodes.size():
		var node := _nodes[k]
		var base_y := sim.spots[k].y + HOVER_Y
		if sim.taken[k] == 0:
			node.visible = true
			node.scale = Vector3.ONE
			node.position.y = base_y + sin(_t * BOB_SPEED + float(k) * 0.9) * BOB_AMP
			_rings[k].rotation.y = _t * SPIN_SPEED + float(k) * 0.6
		elif _pop[k] < POP_TIME:
			if _pop[k] < 0.0:
				_pop[k] = 0.0
			_pop[k] += delta
			var f := clampf(_pop[k] / POP_TIME, 0.0, 1.0)
			node.position.y = base_y + f * 1.1
			node.scale = Vector3.ONE * maxf(0.01, 1.0 - f)
			_rings[k].rotation.y += delta * 12.0
			node.visible = f < 1.0
		else:
			node.visible = false
