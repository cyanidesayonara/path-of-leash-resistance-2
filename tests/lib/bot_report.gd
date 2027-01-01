class_name BotReport
extends RefCounted
## What a mission bot's run came to, for tools/mission_bots.gd.


## What the run came to, one line per goal and one for the mission.
static func lines(bot: MissionBot) -> Array[String]:
	var world := bot.world
	var out: Array[String] = []
	var m := world.mission
	for g in m.done.size():
		var id := m.mission.goals[g].id
		if m.done[g] == 1:
			out.append(
				(
					"%s met at %.1f s in %d tries"
					% [id, bot.met_at[g] / float(SimClock.HZ), bot.tries[g]]
				)
			)
			if bot.tries[g] >= MissionBot.FEEL_TRIES:
				out.append("FEEL %s took %d tries: a feel item for its card" % [id, bot.tries[g]])
		else:
			out.append("%s NOT met (%d tries)" % [id, bot.tries[g]])
	var ap := world.autopilots[0]
	var traffic := world.hazards.hits if world.hazards != null else 0
	var ends: Array = [["playing", "finished", "failed"][m.state], world.tick / float(SimClock.HZ)]
	ends += [m.stars(), m.cracks, ap.bumps, ap.falls, traffic]
	out.append("mission %s at %.1f s, %d stars, cracks %s (bumps %d, falls %d, traffic %d)" % ends)
	return out


## One line on what she is doing, for tools/mission_bots.gd --trace.
static func status(bot: MissionBot) -> String:
	var world := bot.world
	var goal := bot.goal
	var id := world.mission.mission.goals[goal].id if goal >= 0 else "-"
	var rope := world.ropes[0]
	var now := [world.tick / float(SimClock.HZ), id, bot.tries[goal] if goal >= 0 else 0, bot._t]
	var at := [world.dogs[0].position, world.humans[0].position, rope.static_winding]
	var way := [rope.contacts, world.tugs[0].state, bot._path_i, bot._path.size(), bot._path_to]
	var line := "%6.1f s %s try %d %.0f dog %.2v human %.2v rope %.1f/%d tug %d path %d/%d %.1v"
	return line % (now + at + way)
