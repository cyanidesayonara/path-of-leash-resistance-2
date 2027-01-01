class_name CrowdSim
extends RefCounted
## Pedestrians and other dog walkers crossing the plaza (docs/specs/people.md,
## backlog 28): bodies every player's leash catches and slides round, and NPC
## dog walkers whose real RopeSim leashes tangle with yours through RopeCross.

enum Still { WALKS, STANDS, SITS }
## How near the nearest dog or human is: FAR and somebody goes by fewer, longer steps.
enum { FAR, MID, NEAR }

const PED_SPEED := 1.15  # m/s
const WALKER_SPEED := 1.2  # m/s
const HUMAN_RADIUS := 0.28  # m
const HUMAN_HEIGHT := 1.75  # m
const DOG_RADIUS := 0.22  # m
const DOG_HEIGHT := 0.55  # m
const DOG_LEAD := 2.0  # m ahead of their human
const DOG_SIDE := 0.45  # m to the right of their human
const NPC_LEASH_REST := 3.2  # m
const HAND_HEIGHT := 0.9  # m
const COLLAR_HEIGHT := 0.35  # m
## What an anchor of this kind has: somebody standing about, or sitting on
## what is there (docs/specs/people.md, Standing about).
const STILL := {
	"stand": Still.STANDS,
	"sit": Still.SITS,
	"sell": Still.STANDS,
	"hawk": Still.STANDS,
	"cheat": Still.STANDS
}
const TRADES: Dictionary[String, CrowdParty.Role] = {
	"sell": CrowdParty.Role.SELLER,
	"hawk": CrowdParty.Role.VENDOR,
	"cheat": CrowdParty.Role.TRICKSTER
}
## Who has come for a festival, and is not there on another day.
const FESTIVE := {"watch": Still.STANDS}
const LOOP := "crowd_pass"  # the routes that go round (tools/passing.py)
const WIDE := "crowd_band"  # and those for whole parties
const CHILD_HEIGHT := 1.15  # m
const NEARBY := 9.0  # m
const SORTS := 8  # ticks from one look at that to the next
const AFAR := 45.0  # m from every dog, where a leash is not solved
const PED_PER_ROUTE := 6  # 3 ped routes * 6 + 2 walkers = 20 on the plaza

var routes: Array = []  # Array[Array[Vector3]] per walker
var is_walker := PackedByteArray()
## Still, and where they look when nothing is going on.
var still := PackedByteArray()
var rests := PackedVector3Array()
var pos := PackedVector3Array()
var facing := PackedVector3Array()
var seg := PackedInt32Array()
var dir := PackedInt32Array()  # +1 forward, -1 backward, 0 as CrowdStroll says
var role := PackedByteArray()
var reach := PackedByteArray()
var dog_pos := PackedVector3Array()
var dog_facing := PackedVector3Array()
## Real RopeSim leashes for NPC dog walkers only, and which walker owns each.
var ropes: Array[RopeSim] = []
var rope_owner := PackedInt32Array()
## What takes them off their routes.
var minds: CrowdMinds
var stroll := CrowdStroll.new()
var blankets := BlanketSim.new()
var leash: CrowdLeash
var _ticks := 0


## Finds every route in `layout` whose _0 anchor has kind "crowd".
static func routes_of(layout: Layout, festive := false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for prefix in layout.route_names():
		var first_id := "%s_0" % prefix
		if layout.anchor_kinds.get(first_id, "") != "crowd":
			continue
		var pts := layout.route(prefix)
		if pts.size() < 2:
			continue
		var walker := prefix.contains("walker")
		if prefix.begins_with(LOOP) or prefix.begins_with(WIDE):
			out.append({"route": pts, "loop": prefix})
			continue
		out.append({"walker": walker, "route": pts, "count": 1 if walker else PED_PER_ROUTE})
	out.append_array(_still_of(layout, STILL))
	if festive:
		out.append_array(_still_of(layout, FESTIVE))
	return out


static func _still_of(layout: Layout, kinds: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids := layout.anchor_kinds.keys()
	ids.sort()
	for id: String in ids:
		if kinds.has(layout.anchor_kinds[id]):
			var at: Array[Vector3] = [layout.anchors[id]]
			var yaw: float = layout.anchor_yaws.get(id, 0.0)
			var face := Vector3(SimMath.sin(yaw), 0.0, SimMath.cos(yaw))
			var what: String = layout.anchor_kinds[id]
			var trade: int = TRADES.get(what, CrowdParty.Role.LOCAL)
			var d := {"route": at, "still": kinds[what], "face": face, "trade": trade}
			if trade == CrowdParty.Role.VENDOR:
				d["blanket"] = BlanketSim.sold_at(layout, at[0])
			out.append(d)
	return out


func _init(defs: Array[Dictionary]) -> void:
	for d in defs:
		var walker: bool = d.get("walker", false)
		var rt: Array[Vector3] = d["route"]
		var usual: int = d.get("count", 1)
		var count := StreetDay.heads(usual, d)
		if d.has("still"):
			var how: int = d["still"]
			var face: Vector3 = d["face"]
			_stand(rt, how, face)
			role[-1] = d.get("trade", CrowdParty.Role.LOCAL)
			var blanket: String = d.get("blanket", "")
			if blanket != "":
				blankets.add(blanket, pos.size() - 1)
			continue
		if d.has("loop"):
			var loop: String = d["loop"]
			if loop.begins_with(WIDE):
				stroll.fill_wide(self, rt, loop.contains("sights"), d)
			else:
				stroll.fill(self, rt, loop.contains("beer"), d)
			continue
		for k in count:
			var frac := (float(k) + 0.5) / float(maxi(count, 1))
			var start_p := rt[0].lerp(rt[1], frac)
			var forward := rt[1] - rt[0]
			var flat := Vector3(forward.x, 0.0, forward.z)
			var face := flat.normalized() if flat.length_squared() > 1e-6 else Vector3.RIGHT
			var d_sign := 1 if (k % 2 == 0) else -1
			var idx := pos.size()
			routes.append(rt)
			is_walker.append(1 if walker else 0)
			still.append(Still.WALKS)
			rests.append(Vector3.ZERO)
			pos.append(start_p)
			facing.append(face * float(d_sign))
			seg.append(0 if d_sign > 0 else 1)
			dir.append(d_sign)
			role.append(CrowdParty.Role.LOCAL)
			var dp := _npc_dog_target(start_p, face * float(d_sign))
			dog_pos.append(dp)
			dog_facing.append(face * float(d_sign))
			if walker:
				var rope := RopeSim.new()
				rope.rest = NPC_LEASH_REST
				rope.reset(_collar(dp), _hand(start_p, face * float(d_sign)))
				ropes.append(rope)
				rope_owner.append(idx)
	reach.resize(pos.size())
	reach.fill(MID)
	minds = CrowdMinds.new(pos.size())
	leash = CrowdLeash.new(pos.size())


## Somebody of CrowdStroll's, at `p` on their way along `way`.
func stroller(p: Vector3, way: Vector3, what: int) -> void:
	_stand([p], Still.WALKS, way)
	dir[-1] = 0
	role[-1] = what


func _stand(rt: Array[Vector3], how: int, face: Vector3) -> void:
	routes.append(rt)
	is_walker.append(0)
	still.append(how)
	rests.append(face)
	pos.append(rt[0])
	facing.append(face)
	seg.append(0)
	dir.append(1)
	role.append(CrowdParty.Role.LOCAL)
	dog_pos.append(rt[0])
	dog_facing.append(face)


## Whether nothing takes passerby `i` from what they are at: a dog walker has
## their hands full, and whoever sits, sits.
func settled(i: int) -> bool:
	return is_walker[i] == 1 or still[i] == Still.SITS


func size() -> int:
	return pos.size()


func step(dt: float, world: SimWorld = null) -> void:
	_ticks += 1
	if world != null:
		_sort(world)
		leash.step(world, self, dt, _ticks)
	stroll.step(world, self, dt, _ticks)
	for i in pos.size():
		if dir[i] == 0 or not minds.own(i):
			continue
		if still[i] != Still.WALKS and pos[i] == rests_at(i):
			facing[i] = rests[i]
			continue
		var rt: Array[Vector3] = routes[i]
		var spd := (WALKER_SPEED if is_walker[i] == 1 else PED_SPEED) * leash.slowed(i)
		if leash.reeling(i):
			continue
		var target_idx := seg[i] + dir[i]
		if target_idx < 0 or target_idx >= rt.size():
			dir[i] = -dir[i]
			target_idx = clampi(seg[i] + dir[i], 0, rt.size() - 1)
		var target := rt[target_idx]
		var to := Vector3(target.x - pos[i].x, 0.0, target.z - pos[i].z)
		var dist := to.length()
		var step_d := spd * dt
		if dist <= step_d:
			pos[i] = target
			seg[i] = target_idx
			if seg[i] <= 0:
				dir[i] = 1
			elif seg[i] >= rt.size() - 1:
				dir[i] = -1
		else:
			var f := to / dist
			facing[i] = f
			pos[i] += f * step_d
		if is_walker[i] == 1:
			var want := _npc_dog_target(pos[i], facing[i])
			dog_pos[i] = dog_pos[i].move_toward(want, spd * 1.4 * dt)
			dog_facing[i] = facing[i]
	if world != null:
		blankets.step(world, dt)


## Who is near a dog or a human, who is not, and who is out of everybody's sight.
func _sort(world: SimWorld) -> void:
	for i in range(_ticks % SORTS, pos.size(), SORTS):
		var gap := INF
		for d in world.dogs:
			gap = minf(gap, pos[i].distance_squared_to(d.position))
		for h in world.humans:
			gap = minf(gap, pos[i].distance_squared_to(h.position))
		reach[i] = NEAR if gap < NEARBY * NEARBY else MID if gap < AFAR * AFAR else FAR


## Steps each NPC dog walker's RopeSim leash against obstacles and bodies. Out of
## everybody's sight, AFAR from every one of `dogs`, it only hangs there: solving it
## costs as much as a hundred passersby.
func step_ropes(obs: RopeObstacles, bodies: Array[Vector4], dogs: Array[DogSim] = []) -> void:
	for k in ropes.size():
		var wi := rope_owner[k]
		var collar := _collar(dog_pos[wi])
		var hand := _hand(pos[wi], facing[wi])
		if _afar(pos[wi], dogs):
			_hang(ropes[k], collar, hand)
		else:
			ropes[k].step(collar, hand, obs, bodies, -1, -1)


static func _hang(rope: RopeSim, a: Vector3, b: Vector3) -> void:
	var spare := maxf(rope.rest - a.distance_to(b), 0.0)
	var sag := minf(sqrt(0.375 * spare * a.distance_to(b)), COLLAR_HEIGHT)
	var last := RopeSim.N - 1
	for i in RopeSim.N:
		var t := float(i) / last
		var p := a.lerp(b, t)
		p.y -= 4.0 * sag * t * (1.0 - t)
		rope.points[i] = p
		rope.prev[i] = p
		rope.touch[i] = -1


static func _afar(p: Vector3, dogs: Array[DogSim]) -> bool:
	for d in dogs:
		if p.distance_squared_to(d.position) < AFAR * AFAR:
			return false
	return not dogs.is_empty()


## Appends every walking or standing passerby and NPC dog as
## Vector4(x, top_y, z, radius) for RopeSim body clearance. Sitters rest on a
## bench or chair solid that already holds the leash; adding a taller cylinder
## over a low seat blocks RopeLift and traps the leash against the seat.
func append_bodies(out: Array[Vector4]) -> void:
	for i in pos.size():
		if still[i] == Still.SITS or (dir[i] == 0 and reach[i] != NEAR) or leash.passes(i):
			continue
		var p := pos[i]
		var tall := CHILD_HEIGHT if role[i] == CrowdParty.Role.CHILD else HUMAN_HEIGHT
		out.append(Vector4(p.x, p.y + tall, p.z, HUMAN_RADIUS))
		if is_walker[i] == 1:
			var dp := dog_pos[i]
			out.append(Vector4(dp.x, dp.y + DOG_HEIGHT, dp.z, DOG_RADIUS))


## Where they stand about, and come back to.
func rests_at(i: int) -> Vector3:
	var rt: Array[Vector3] = routes[i]
	return rt[0]


func write_state(out: StreamPeerBuffer) -> void:
	for i in pos.size():
		out.put_32(seg[i])
		out.put_32(dir[i])
		out.put_double(pos[i].x)
		out.put_double(pos[i].z)
		if is_walker[i] == 1:
			out.put_double(dog_pos[i].x)
			out.put_double(dog_pos[i].z)
	for r in ropes:
		r.write_state(out)
	minds.write_state(out)
	stroll.write_state(out)
	leash.write_state(out)
	blankets.write_state(out)


static func _npc_dog_target(human_p: Vector3, face: Vector3) -> Vector3:
	var right := Vector3(-face.z, 0.0, face.x)
	return human_p + face * DOG_LEAD + right * DOG_SIDE


static func _hand(human_p: Vector3, face: Vector3) -> Vector3:
	var right := Vector3(-face.z, 0.0, face.x)
	return human_p + (face * 0.25 + right * 0.25) + Vector3(0.0, HAND_HEIGHT, 0.0)


static func _collar(dp: Vector3) -> Vector3:
	return dp + Vector3(0.0, COLLAR_HEIGHT, 0.0)
