class_name BlanketView
extends Node3D
## Draws BlanketSim: the blanket gathered up by its strings into a sack over the
## shoulder, the whistle that does it, and all of it laid out again.

const GATHERS := 0.45  # s
const LAYS_OUT := 1.1  # s
const ON_BACK := Vector3(0.2, 0.95, 0.2)  # m from their feet, before they are any taller
const SACK := Vector3(0.25, 0.31, 0.23)  # m, half of it
const CLOTH := Color("#ece8dc")
const STRING := Color("#8c8474")
const LEAST := 0.001

var _sim: BlanketSim
var _crowd: CrowdView
var _laid: Array[Node3D] = []
var _flat: Array[Transform3D] = []
var _sacks: Array[MeshInstance3D] = []
var _up := PackedFloat32Array()
var _heard := 0
var _whistle: AudioStreamPlayer3D


static func open(crowd: CrowdView, sim: CrowdSim, greybox: Node3D) -> BlanketView:
	if sim.blankets.ids.is_empty():
		return null
	var v := BlanketView.new()
	v.name = "Blankets"
	v._sim = sim.blankets
	v._crowd = crowd
	v._heard = sim.blankets.whistles
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	var mesh := sack()
	for id in sim.blankets.ids:
		var node := greybox.get_node_or_null(NodePath(id.validate_node_name())) as Node3D
		v._laid.append(node)
		v._flat.append(node.transform if node != null else Transform3D.IDENTITY)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.visible = false
		v.add_child(mi)
		v._sacks.append(mi)
		v._up.append(0.0)
	v._whistle = AudioStreamPlayer3D.new()
	v._whistle.stream = StreetSynth.of("whistle")
	v._whistle.unit_size = 9.0
	v._whistle.max_distance = 50.0
	v.add_child(v._whistle)
	crowd.add_child(v)
	return v


static func sack() -> ArrayMesh:
	var k := KitMesh.new()
	k.ball(CLOTH, SACK, Vector3.ZERO)
	k.stick(CLOTH, 0.05, Vector3(0.0, 0.25, 0.0), Vector3(-0.02, 0.38, -0.08))
	k.stick(STRING, 0.012, Vector3(-0.02, 0.37, -0.08), Vector3(-0.05, 0.38, -0.3))
	return k.sewn()


func _process(delta: float) -> void:
	if _sim.whistles != _heard:
		_heard = _sim.whistles
		_whistle.position = _crowd.places()[_sim.sellers[_sim.by]].origin + Vector3.UP * 1.6
		_whistle.play()
	for k in _up.size():
		var on := _sim.away(k)
		_up[k] = move_toward(_up[k], 1.0 if on else 0.0, delta / (GATHERS if on else LAYS_OUT))
		var share := smoothstep(0.0, 1.0, _up[k])
		var i := _sim.sellers[k]
		if _laid[k] != null:
			_laid[k].visible = share < 1.0
			var size := maxf(1.0 - share, LEAST)
			# its strings pull it in and its middle up
			_laid[k].transform = _flat[k].scaled_local(Vector3(size, 1.0 + 3.0 * share, size))
		_sacks[k].visible = share > 0.0 and _crowd.in_sight(i)
		if _sacks[k].visible:
			var at := ON_BACK + Vector3.UP * _crowd.lift(i)
			var big := Basis.from_scale(Vector3.ONE * maxf(share, LEAST))
			_sacks[k].transform = _crowd.places()[i] * Transform3D(big, at)
