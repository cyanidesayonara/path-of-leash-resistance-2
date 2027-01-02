class_name StreetScenes
extends RefCounted
## The small scenes a layout has (docs/specs/street-scenes.md), by what they
## are: made from its `scene` anchors, stepped after the dogs' business, in the
## state hash.

const ANCHOR := "scene_"
## What there is, and the anchors each needs besides its own.
const NEEDS: Dictionary[String, Array] = {
	"grill": ["cook"],
	"bury": ["child"],
	"lunch": ["fisherman"],
	"photo": ["phone"],
}

var all: Dictionary[String, StreetScene] = {}


## The ones in `layout`, or null where there are none. `world` has its dogs by now.
static func of(layout: Layout, world: SimWorld) -> StreetScenes:
	var out := StreetScenes.new()
	for what: String in NEEDS:
		if not has_in(layout, what):
			continue
		var s := _made(what)
		s.at = layout.anchors[ANCHOR + what]
		for place: String in NEEDS[what]:
			s.places[place] = layout.anchors[ANCHOR + what + "_" + place]
		s.rng = SimRng.for_system(world.world_seed, ANCHOR + what)
		s.won.resize(world.dogs.size())
		s.ate.resize(world.dogs.size())
		s.begin(world)
		out.all[what] = s
	return null if out.all.is_empty() else out


static func has_in(layout: Layout, what: String) -> bool:
	if not NEEDS.has(what) or not layout.anchors.has(ANCHOR + what):
		return false
	for place: String in NEEDS[what]:
		if not layout.anchors.has(ANCHOR + what + "_" + place):
			return false
	return true


func step(world: SimWorld) -> void:
	for what in all:
		all[what].t += SimClock.DT
		all[what].step(world)


func tally(what: String) -> int:
	return all[what].wins if all.has(what) else 0


## What pair `i`'s dog ate that was not for her.
func ate(i: int) -> int:
	var n := 0
	for what in all:
		n += all[what].ate[i]
	return n


func write_state(out: StreamPeerBuffer) -> void:
	for what in all:
		all[what].write_state(out)


static func _made(what: String) -> StreetScene:
	match what:
		"grill":
			return GrillScene.new()
		"bury":
			return BuryScene.new()
		"lunch":
			return LunchScene.new()
	return PhotoScene.new()
