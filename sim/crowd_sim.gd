class_name CrowdSim
extends RefCounted
## Pedestrians and other dog walkers crossing the plaza (docs/specs/people.md,
## backlog 28): bodies every player's leash catches and slides round, and NPC
## dog walkers whose real RopeSim leashes tangle with yours through RopeCross.

enum Still { WALKS, STANDS, SITS }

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
const STILL := {"stand": Still.STANDS, "sit": Still.SITS}
## Who has come for a festival, and is not there on another day.
const FESTIVE := {"watch": Still.STANDS}
const PED_PER_ROUTE := 6  # 3 ped routes * 6 + 2 walkers = 20 on the plaza

var routes: Array = []  # Array[Array[Vector3]] per walker
var is_walker := PackedByteArray()
## Still, and where they look when nothing is going on.
var still := PackedByteArray()
var rests := PackedVector3Array()
var pos := PackedVector3Array()
var facing := PackedVector3Array()
var seg := PackedInt32Array()
var dir := PackedInt32Array()  # +1 forward, -1 backward
var dog_pos := PackedVector3Array()
var dog_facing := PackedVector3Array()
## Real RopeSim leashes for NPC dog walkers only, and which walker owns each.
var ropes: Array[RopeSim] = []
var rope_owner := PackedInt32Array()
## What takes them off their routes.
var minds: CrowdMinds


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
			out.append({"route": at, "still": kinds[layout.anchor_kinds[id]], "face": face})
	return out


func _init(defs: Array[Dictionary]) -> void:
	for d in defs:
		var walker: bool = d.get("walker", false)
		var rt: Array[Vector3] = d["route"]
		var count: int = d.get("count", 1)
		if d.has("still"):
			var how: int = d["still"]
			var face: Vector3 = d["face"]
			_stand(rt, how, face)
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
			var dp := _npc_dog_target(start_p, face * float(d_sign))
			dog_pos.append(dp)
			dog_facing.append(face * float(d_sign))
			if walker:
				var rope := RopeSim.new()
				rope.rest = NPC_LEASH_REST
				rope.reset(_collar(dp), _hand(start_p, face * float(d_sign)))
				ropes.append(rope)
				rope_owner.append(idx)
	minds = CrowdMinds.new(pos.size())


func _stand(rt: Array[Vector3], how: int, face: Vector3) -> void:
	routes.append(rt)
	is_walker.append(0)
	still.append(how)
	rests.append(face)
	pos.append(rt[0])
	facing.append(face)
	seg.append(0)
	dir.append(1)
	dog_pos.append(rt[0])
	dog_facing.append(face)


## Whether nothing takes passerby `i` from what they are at: a dog walker has
## their hands full, and whoever sits, sits.
func settled(i: int) -> bool:
	return is_walker[i] == 1 or still[i] == Still.SITS


func size() -> int:
	return pos.size()


func step(dt: float) -> void:
	for i in pos.size():
		if not minds.own(i):
			continue
		if still[i] != Still.WALKS and pos[i] == rests_at(i):
			facing[i] = rests[i]
			continue
		var rt: Array[Vector3] = routes[i]
		var spd := WALKER_SPEED if is_walker[i] == 1 else PED_SPEED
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


## Steps each NPC dog walker's RopeSim leash against obstacles and bodies.
func step_ropes(obs: RopeObstacles, bodies: Array[Vector4]) -> void:
	for k in ropes.size():
		var wi := rope_owner[k]
		ropes[k].step(_collar(dog_pos[wi]), _hand(pos[wi], facing[wi]), obs, bodies, -1, -1)


## Appends every walking or standing passerby and NPC dog as
## Vector4(x, top_y, z, radius) for RopeSim body clearance. Sitters rest on a
## bench or chair solid that already holds the leash; adding a taller cylinder
## over a low seat blocks RopeLift and traps the leash against the seat.
func append_bodies(out: Array[Vector4]) -> void:
	for i in pos.size():
		if still[i] == Still.SITS:
			continue
		var p := pos[i]
		out.append(Vector4(p.x, p.y + HUMAN_HEIGHT, p.z, HUMAN_RADIUS))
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


static func _npc_dog_target(human_p: Vector3, face: Vector3) -> Vector3:
	var right := Vector3(-face.z, 0.0, face.x)
	return human_p + face * DOG_LEAD + right * DOG_SIDE


static func _hand(human_p: Vector3, face: Vector3) -> Vector3:
	var right := Vector3(-face.z, 0.0, face.x)
	return human_p + (face * 0.25 + right * 0.25) + Vector3(0.0, HAND_HEIGHT, 0.0)


static func _collar(dp: Vector3) -> Vector3:
	return dp + Vector3(0.0, COLLAR_HEIGHT, 0.0)
