class_name BotPests
extends RefCounted
## A mission bot's answer to street pests (backlog T21,
## docs/specs/street-pests.md): she barks a pickpocket off her human, as a
## player who sees the warning over them does, and goes and barks at one when
## a goal asks for it.

## What a player needs to see the warning and press the button.
const REACTION := 0.3  # s
## A pest goal: from here she barks, well inside a bark's reach.
const BARK_FROM := 4.0  # m


## The same input, with a bark in it while a pickpocket is about to swipe.
static func warned(world: SimWorld, p_f: InputFrame, lapping := false) -> InputFrame:
	var f := p_f if lapping else BotTraffic.hauled_by(world, p_f)
	var pests := world.pests
	if pests == null:
		return f
	for i in pests.kinds.size():
		if (
			pests.kinds[i] == PestSim.Kind.PICKPOCKET
			and pests.state[i] == PestSim.State.WARN
			and pests.target_pair[i] == 0
			and pests.timer[i] <= PestSim.PICK_WARN_TIME - REACTION
		):
			var way := BotTraffic.flat(pests.pos[i] - world.dogs[0].position)
			if way.length() < Barking.PEST:
				return bark(world, f.move)
			# at the end of a full leash a bark falls short of whoever is behind
			# her human: back to them first
			return InputFrame.make(way.normalized(), InputFrame.Act.SPRINT)
	return f


## A bark is a press: held on from the tick before, it has to be let go first.
static func bark(world: SimWorld, move := Vector2.ZERO) -> InputFrame:
	return InputFrame.make(move, 0 if world.dogs[0].mouthing else InputFrame.Act.MARK)


## The live pest nearest her that goal `g` counts, or Vector3.INF.
static func nearest(world: SimWorld, g: MissionGoal) -> Vector3:
	var best := Vector3.INF
	if world.pests == null:
		return best
	var dog := world.dogs[0].position
	for at in world.pests.spin_targets(g.what):
		if dog.distance_squared_to(at) < dog.distance_squared_to(best):
			best = at
	return best


## Whether she is near enough to that pest to bark at it.
static func in_reach(world: SimWorld, at: Vector3) -> bool:
	return at != Vector3.INF and BotTraffic.flat(at - world.dogs[0].position).length() <= BARK_FROM
