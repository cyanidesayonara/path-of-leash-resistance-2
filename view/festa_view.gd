class_name FestaView
extends Node3D
## A barri's festival round the walk being played (Mission.festival,
## docs/specs/festa-de-gracia.md): the decorated streets, opened up between
## the camera and the dogs and humans. Reads the sim and never writes it.

const MOST := 4  # bodies the shader opens up for
const NOBODY := Vector3(0, -1000, 0)
const CHEST := 0.6  # m

var _world: SimWorld
var _paper: ShaderMaterial


## The festival of the mission in `world`, under `parent`, in the drawn `city`;
## null for a walk on an ordinary day.
static func open(parent: Node, world: SimWorld, layout: Layout, city: Node3D) -> Node3D:
	if world.mission == null or world.mission.mission.festival == "":
		return null
	if world.cremada != null:
		var night := CremadaView.new()
		parent.add_child(night)
		night.bind(world, layout, city)
		return night
	var v := FestaView.new()
	v._world = world
	v._paper = FestaStreets.material()
	v.add_child(FestaStreets.build(layout, v._paper))
	parent.add_child(v)
	v.look()
	return v


func _process(_delta: float) -> void:
	look()


## Tells the canopies who must stay in sight.
func look() -> void:
	var seen := PackedVector3Array()
	for d in _world.dogs:
		seen.append(d.position + Vector3.UP * CHEST)
	for h in _world.humans:
		seen.append(h.position + Vector3.UP * CHEST)
	seen.resize(mini(seen.size(), MOST))
	while seen.size() < MOST:
		seen.append(NOBODY)
	_paper.set_shader_parameter("seen", seen)
