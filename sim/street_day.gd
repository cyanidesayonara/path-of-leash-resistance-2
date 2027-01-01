class_name StreetDay
extends RefCounted
## What is on today (docs/specs/street-life.md, What is on today): how many people are
## out, by the hour and the weather and a little by the day, who they are, and whether
## the giants and the castellers have a reason to be. Said once, as a walk starts.

## How full the streets are in each light of a walk, 1 as the layout has them.
const HOURS: Dictionary[String, float] = {
	"dawn": 0.18, "": 1.0, "day": 1.0, "golden": 1.3, "cloudy": 0.85, "night": 0.8
}
const RAIN := 0.12  # of that, in the rain
const LUCK := 0.15  # either way, from one day to another
const FESTIVAL := 1.4
const ONE_IN := 6  # ordinary days on which the giants or the tower are out
const DESERTED := 0.3  # below this nobody has anything laid out to sell
const TRADES: Array[String] = ["manta", "shell_game"]
const THEIRS: Array[String] = ["hawk", "cheat", "stand"]
const ROUND_IT := 1.4  # m, in which an anchor belongs to what is sold there
const GIANTS: Array[MissionGoal.Kind] = [MissionGoal.Kind.ROSETTE, MissionGoal.Kind.WRAP_GEGANT]


## How full the streets are on `m`, on the day `world_seed` makes it.
static func share(m: Mission, world_seed: int) -> float:
	var luck := 1.0 + LUCK * (2.0 * _roll(world_seed, "day", 0) - 1.0)
	return _hour(m) * luck


static func _hour(m: Mission) -> float:
	var full: float = HOURS.get(m.light, 1.0)
	full = FESTIVAL if m.festival != "" else full
	return full * (RAIN if m.weather == "rain" else 1.0)


## Nobody lays a blanket out in the rain or before breakfast: takes them off `layout`,
## with whoever sells there and whoever looks, before anything is built.
static func pack_up(m: Mission, layout: Layout) -> void:
	if _hour(m) >= DESERTED:
		return
	var gone: Array[Vector3] = []
	for s in layout.solids:
		if s.kind.id in TRADES:
			gone.append(s.center)
	for id: String in layout.anchor_kinds.keys():
		if layout.anchor_kinds[id] in THEIRS:
			var at := layout.anchors[id]
			for p in gone:
				if Vector2(at.x - p.x, at.z - p.z).length() < ROUND_IT:
					layout.forget(id)
					break
	layout.take_away(TRADES)


## Peoples the streets of `world` for `m`.
static func open(world: SimWorld, m: Mission) -> void:
	if m.layout == null:
		return
	if m.boss != "":
		_make_way(world, m.layout)
		return
	var full := share(m, world.world_seed)
	var festive := m.festival == CremadaSim.KIND
	if world.crowd != null:
		var who := CrowdSim.routes_of(m.layout, festive)
		world.crowd = CrowdSim.new(out(who, full, world.world_seed))
	if world.riders != null:
		var ride: Array[Dictionary] = []
		var defs := RiderSim.routes_of(m.layout)
		for k in defs.size():
			if _roll(world.world_seed, "rider", k) < full:
				ride.append(defs[k])
		world.riders = RiderSim.new(ride, CarSim.of(m.layout, minf(full, 1.0)))
	if not occasion(m, world.world_seed):
		world.gegant = null
		world.castellers = null


## Nobody strolls or rides through a square with a boss in it: those who pass by have
## gone round another way, and whoever lives there stays to look.
static func _make_way(world: SimWorld, layout: Layout) -> void:
	world.riders = null
	if world.crowd == null:
		return
	var stay: Array[Dictionary] = []
	for d in CrowdSim.routes_of(layout):
		if not d.has("loop"):
			stay.append(d)
	world.crowd = CrowdSim.new(stay) if not stay.is_empty() else null
	world.castellers = null


## Those of `who` who are out when the streets are `full`. Somebody walks the dog and
## somebody minds the shop whatever the day is like.
static func out(who: Array[Dictionary], full: float, world_seed: int) -> Array[Dictionary]:
	var some: Array[Dictionary] = []
	for k in who.size():
		var d := who[k]
		var dice := _roll(world_seed, "who", k)
		if d.has("still"):
			var trade: int = d.get("trade", CrowdParty.Role.LOCAL)
			if trade != CrowdParty.Role.LOCAL or dice < full:
				some.append(d)
			continue
		if d.get("walker", false):
			some.append(d)
			continue
		var fewer := d.duplicate()
		fewer["full"] = full
		fewer["dice"] = dice
		some.append(fewer)
	return some


## How many of `usual` that makes: a fraction of somebody is there on some days.
static func heads(usual: int, d: Dictionary) -> int:
	if not d.has("full"):
		return usual
	var full: float = d["full"]
	var dice: float = d["dice"]
	return floori(usual * full + dice)


## Giants and human towers come out for a festival, for a goal that needs them, and on
## some fine days because somewhere in the city it is always somebody's.
static func occasion(m: Mission, world_seed: int) -> bool:
	if m.festival != "":
		return true
	for g in m.goals + m.coop_goals:
		if g.kind in GIANTS:
			return true
	var fine := _hour(m) >= 1.0
	return fine and _roll(world_seed, "occasion", 0) < 1.0 / ONE_IN


static func _roll(world_seed: int, what: String, k: int) -> float:
	var h := SimRng.fnv1a("%s %d" % [what, k], SimRng.fnv1a(str(world_seed)))
	# stirred once more: two of a kind differ in one letter, and FNV barely spreads the last
	h = (h ^ (h >> 31)) & 0xFFFFFFFF
	h = (h * 2654435761) & 0xFFFFFFFF
	h = ((h ^ (h >> 15)) * 2246822519) & 0xFFFFFFFF
	return float((h ^ (h >> 13)) & 0xFFFFF) / 0x100000
