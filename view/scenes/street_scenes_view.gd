class_name StreetScenesView
extends Node3D
## The small scenes of a barri (docs/specs/street-scenes.md), each by its own
## SceneCast. Nobody is posed or drawn who is too far off to be seen.

const SEEN := 55.0  # m from a dog

var casts: Dictionary[String, SceneCast] = {}
var _world: SimWorld


static func open(parent: Node, world: SimWorld, city: Node3D) -> StreetScenesView:
	if world == null or world.scenes == null:
		return null
	var v := StreetScenesView.new()
	parent.add_child(v)
	v.bind(world, city)
	return v


func bind(world: SimWorld, city: Node3D) -> void:
	_world = world
	for what in world.scenes.all:
		var c := _cast(what)
		c.name = what.capitalize()
		add_child(c)
		c.bind(world, city)
		casts[what] = c
	draw(0.0)


func _process(delta: float) -> void:
	draw(delta)


func draw(dt: float) -> void:
	if _world == null or _world.scenes == null:
		return
	for what in casts:
		var c := casts[what]
		c.visible = StreetScene.dog_by(_world, _world.scenes.all[what].at, SEEN) >= 0
		if c.visible:
			c.draw(dt)


static func _cast(what: String) -> SceneCast:
	match what:
		"grill":
			return GrillCast.new()
		"bury":
			return BuryCast.new()
		"lunch":
			return LunchCast.new()
	return PhotoCast.new()
