class_name CastellersView
extends Node3D
## Renders the Castellers human tower (CastellersSim): a burgundy-shirted pinya
## base, three rising tiers, the red-helmeted enxaneta raising one hand at the
## summit, wobble sway, and a crisp "Aleta!" / "Equilibri!" callout.

const SHIRT_COLOR := Color("#9e2234")
const PANTS_COLOR := Color("#f2ede4")
const SASH_COLOR := Color("#1c1e24")
const SKIN_COLOR := Color("#e8c39e")
const HELMET_COLOR := Color("#d93829")
const TIER_H := 1.45  # m per tier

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
	var shirt := _mat(SHIRT_COLOR)
	var pants := _mat(PANTS_COLOR)
	var sash := _mat(SASH_COLOR)
	var skin := _mat(SKIN_COLOR)
	var helmet := _mat(HELMET_COLOR)
	# Circular pinya base (8 castellers ringed together)
	for i in 8:
		var ang := float(i) * TAU / 8.0
		var p := _casteller(shirt, pants, sash, skin, false, helmet)
		p.position = Vector3(cos(ang) * 1.15, 0.0, sin(ang) * 1.15)
		p.rotation.y = -ang + PI * 0.5
		add_child(p)
	# Swaying upper tower container
	_tower = Node3D.new()
	add_child(_tower)
	# Three rising tiers (3, 2, 1 castellers)
	var tier_counts := [3, 2, 1]
	var tier_radii := [0.55, 0.34, 0.0]
	for t_idx in tier_counts.size():
		var tnode := Node3D.new()
		var cnt: int = tier_counts[t_idx]
		var rad: float = tier_radii[t_idx]
		for k in cnt:
			var ang := float(k) * TAU / float(cnt)
			var m := _casteller(shirt, pants, sash, skin, false, helmet)
			m.position = Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
			tnode.add_child(m)
		_tower.add_child(tnode)
		_tiers.append(tnode)
	# Little enxaneta at the summit with red helmet
	_enxaneta = _casteller(shirt, pants, sash, skin, true, helmet)
	_enxaneta.scale = Vector3.ONE * 0.72
	_tower.add_child(_enxaneta)
	# Callout label above the summit
	_callout = Label3D.new()
	_callout.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_callout.font_size = 34
	_callout.outline_size = 8
	_callout.pixel_size = 0.016
	_callout.modulate = Color("#ffb020")
	_callout.outline_modulate = Color("#14203d")
	_callout.position = Vector3(0.0, 6.8, 0.0)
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


static func _casteller(
	shirt: Material,
	pants: Material,
	sash: Material,
	skin: Material,
	is_child: bool,
	helmet: Material
) -> Node3D:
	var root := Node3D.new()
	var legs := MeshInstance3D.new()
	var lc := CylinderMesh.new()
	lc.top_radius = 0.18
	lc.bottom_radius = 0.16
	lc.height = 0.72
	lc.radial_segments = 8
	legs.mesh = lc
	legs.material_override = pants
	legs.position = Vector3(0.0, 0.36, 0.0)
	root.add_child(legs)
	var faixa := MeshInstance3D.new()
	var fc := CylinderMesh.new()
	fc.top_radius = 0.21
	fc.bottom_radius = 0.21
	fc.height = 0.18
	fc.radial_segments = 8
	faixa.mesh = fc
	faixa.material_override = sash
	faixa.position = Vector3(0.0, 0.76, 0.0)
	root.add_child(faixa)
	var torso := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.22
	tc.bottom_radius = 0.20
	tc.height = 0.56
	tc.radial_segments = 8
	torso.mesh = tc
	torso.material_override = shirt
	torso.position = Vector3(0.0, 1.12, 0.0)
	root.add_child(torso)
	var head := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.18
	hs.height = 0.36
	hs.radial_segments = 8
	hs.rings = 5
	head.mesh = hs
	head.material_override = helmet if is_child else skin
	head.position = Vector3(0.0, 1.56, 0.0)
	root.add_child(head)
	return root


static func _mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.78
	return m
