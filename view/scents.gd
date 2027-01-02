class_name Scents
extends Node3D
## What a dog with a nose smells (docs/specs/dog-traits.md, Millie): ribbons
## of scent drifting in from what is left to do, what the Llista still hides
## the cat and dogs she has not met. Faint in passing, and with Sniff held, from anywhere.
## Drawing only: the walk is the same for a dog who smells nothing. What is
## buried any dog smells, near it with Sniff held (docs/specs/buried-find.md).

enum Of { GOAL, SECRET, CAT, DOG, BURIED }

const COLORS: Dictionary[int, Color] = {
	Of.GOAL: Color("#ffb020"),
	Of.SECRET: Color("#fff1d6"),
	Of.CAT: Color("#ff7fb0"),
	Of.DOG: Color("#3fc1b0"),
	Of.BURIED: Color("#ffb020"),
}
const PASSING := 8.0  # m, how far she smells without trying
const PASSING_TOP := DogSim.SPEED * 1.1  # m/s, and not at a sprint
const PASSING_SHARE := 0.45
const FARTHEST := 5.5  # m from her nose that a ribbon is drawn
const NEAREST := 0.5  # m, where it reaches it
const NOSE := 0.35  # m above her feet
const TOP := 1.1  # m, no ribbon starts higher over her feet
const RISE := 3.5  # 1/s, how fast a scent comes
const FADE := 1.6  # 1/s, and goes
const SEGMENTS := 26
const WIDTH := 0.15  # m, half of the widest
const DRIFT := 1.5  # m/s toward her
const SAME := 1.0  # m, two errands at one place smell as one
const MOST: Dictionary[int, int] = {Of.GOAL: 2, Of.SECRET: 1, Of.CAT: 1, Of.DOG: 1, Of.BURIED: 1}

## The barri's Llista as it stands, when one is being kept.
var watch: LlistaWatch
var cat := Vector3.INF
## The dogs about whom you have not met (SessionCast).
var strangers := PackedVector3Array()
var _world: SimWorld
var _mesh := ImmediateMesh.new()
var _time := 0.0
## What is in the air now, by dog and thing: {at, of, dog, near, share}.
var _airs: Dictionary[String, Dictionary] = {}


func _init() -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func bind(world: SimWorld) -> void:
	_world = world
	cat = Tofu.seat_in(world.solids)


## `noses[k]` is where dog k's nose is drawn, INF for a dog without one; `keen`
## has a 1 for each who smells more than what is buried.
func draw(noses: PackedVector3Array, keen: PackedByteArray, dt: float) -> void:
	_time += dt
	for key in _airs:
		_airs[key]["want"] = 0.0
	for k in noses.size():
		if noses[k].is_finite():
			_smell(k, keen[k] == 1)
	_mesh.clear_surfaces()
	for key: String in _airs.keys():
		var air := _airs[key]
		var share: float = air["share"]
		var want: float = air["want"]
		var rate := RISE if want > share else FADE
		share = move_toward(share, want, rate * dt)
		air["share"] = share
		var dog: int = air["dog"]
		if (share <= 0.0 and want <= 0.0) or not noses[dog].is_finite():
			_airs.erase(key)
		elif share > 0.0:
			_ribbon(air, noses[dog])


## How strongly dog `d` has something `gap` m away, 0 to 1.
static func strength(d: DogSim, gap: float) -> float:
	if d.sniffing:
		return 1.0
	var pace := Vector2(d.velocity.x, d.velocity.z).length()
	if gap > PASSING or pace > PASSING_TOP or d.planted:
		return 0.0
	return PASSING_SHARE * (1.0 - 0.6 * gap / PASSING)


## Where what goal `g` wants is now, INF when it has no smell: a combo or a
## near miss is anywhere, and a boss needs no finding.
static func whereabouts(g: MissionGoal, world: SimWorld) -> Vector3:
	match g.kind:
		MissionGoal.Kind.VISIT, MissionGoal.Kind.WRAP, MissionGoal.Kind.FUNICULAR:
			return g.at
		MissionGoal.Kind.TRACA, MissionGoal.Kind.TRAIN, MissionGoal.Kind.DOMINO:
			return g.at
		MissionGoal.Kind.SPRAY, MissionGoal.Kind.WAVE, MissionGoal.Kind.CASTELL:
			return g.at
		MissionGoal.Kind.KITE, MissionGoal.Kind.SPARKS, MissionGoal.Kind.CREMADA, MissionGoal.Kind.SWIM:
			return g.at
		MissionGoal.Kind.OLLIE:
			return world.skater.position() if world.skater != null else Vector3.INF
		MissionGoal.Kind.CHAIRS:
			return world.chairs.at if world.chairs != null else Vector3.INF
		MissionGoal.Kind.BELL:
			return world.bell.at if world.bell != null else Vector3.INF
		MissionGoal.Kind.LETTERS:
			if world.letters != null and not world.dogs.is_empty():
				return world.letters.next_uncollected(world.dogs[0].position)
			return Vector3.INF
		MissionGoal.Kind.BOAR:
			return world.boars.pos if world.boars != null else Vector3.INF
		MissionGoal.Kind.SNIFF, MissionGoal.Kind.MARK, MissionGoal.Kind.DIG:
			return g.solid.center if g.solid != null else _spot(g, world)
		MissionGoal.Kind.SCATTER:
			return world.flock.spots[world.flock.spot] if world.flock != null else Vector3.INF
		MissionGoal.Kind.BOOP:
			return world.petanca.boule if world.petanca != null else Vector3.INF
		MissionGoal.Kind.ROSETTE, MissionGoal.Kind.WRAP_GEGANT:
			return world.gegant.pos if world.gegant != null else Vector3.INF
		MissionGoal.Kind.PEST:
			return _pest(g, world)
		MissionGoal.Kind.FIND:
			return world.buried.at if world.buried != null else Vector3.INF
		MissionGoal.Kind.SCENE:
			return g.at if world.scenes != null else Vector3.INF
	return Vector3.INF


## The nearest pest goal `g` counts: a pickpocket's trail ends at no dog.
static func _pest(g: MissionGoal, world: SimWorld) -> Vector3:
	var best := Vector3.INF
	if world.pests == null or world.dogs.is_empty():
		return best
	var dog := world.dogs[0].position
	for at in world.pests.spin_targets(g.what):
		if dog.distance_squared_to(at) < dog.distance_squared_to(best):
			best = at
	return best


## The things there are to smell from `p`, nearest first, no more of each
## than MOST.
func around(p: Vector3) -> Array[Dictionary]:
	var out := _only_buried(p)
	if _world.mission != null and _world.mission.state == MissionSim.State.PLAYING:
		var m := _world.mission
		for i in m.mission.goals.size():
			if m.done[i] == 0:
				_add(out, p, whereabouts(m.mission.goals[i], _world), Of.GOAL, "g%d" % i)
	if watch != null:
		for i in watch.llista.size():
			if not watch.is_met(i):
				var g := watch.llista.mission.goals[i]
				_add(out, p, whereabouts(g, _world), Of.SECRET, "s%d" % i)
	_add(out, p, cat, Of.CAT, "cat")
	for i in strangers.size():
		_add(out, p, strangers[i], Of.DOG, "d%d" % i)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["gap"] < b["gap"])
	var left := MOST.duplicate()
	var kept: Array[Dictionary] = []
	for s in out:
		var of: int = s["of"]
		var here: Vector3 = s["at"]
		var same := func(o: Dictionary) -> bool:
			var there: Vector3 = o["at"]
			return there.distance_to(here) < SAME
		if left[of] > 0 and not kept.any(same):
			left[of] -= 1
			kept.append(s)
	return kept


static func _add(out: Array[Dictionary], p: Vector3, at: Vector3, of: Of, key: String) -> void:
	if at.is_finite():
		var gap := Vector2(at.x - p.x, at.z - p.z).length()
		out.append({"at": at, "of": of, "key": key, "gap": gap})


## Where a goal that names no solid can be met: the nearest to the dogs of
## the spots nobody has done it at.
static func _spot(g: MissionGoal, world: SimWorld) -> Vector3:
	var act := MissionGoal.ACTS[g.kind]
	var best := Vector3.INF
	var best_gap := INF
	for i in world.business.spots.size():
		var s := world.business.spots[i]
		if s.kind.business & act == 0:
			continue
		for k in world.dogs.size():
			var gap := s.center.distance_squared_to(world.dogs[k].position)
			if world.business.done[k][i] & act == 0 and gap < best_gap:
				best = s.center
				best_gap = gap
	return best


## What is under the earth near `p`: all a dog with no nose to speak of smells.
func _only_buried(p: Vector3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _world.buried != null and _world.buried.smelled_from(p):
		_add(out, p, _world.buried.at, Of.BURIED, "buried")
	return out


func _smell(k: int, keen: bool) -> void:
	var d := _world.dogs[k]
	if not keen and not d.sniffing:
		return
	for s in around(d.position) if keen else _only_buried(d.position):
		var gap: float = s["gap"]
		var want := strength(d, gap)
		var key := "%d %s" % [k, s["key"]]
		if want <= 0.0 and not _airs.has(key):
			continue
		if not _airs.has(key):
			_airs[key] = {"share": 0.0, "dog": k, "of": s["of"]}
		_airs[key]["want"] = want
		_airs[key]["at"] = s["at"]


## From its source, or as far as she makes it out, to her nose.
func _ribbon(air: Dictionary, nose: Vector3) -> void:
	var at: Vector3 = air["at"]
	var share: float = air["share"]
	var of: int = air["of"]
	var away := Vector3(at.x - nose.x, 0.0, at.z - nose.z)
	var gap := away.length()
	if gap <= NEAREST:
		return
	away /= gap
	var far := minf(gap, FARTHEST)
	var high := clampf(at.y - nose.y, 0.0, TOP) * far / gap
	var aside := Vector3(-away.z, 0.0, away.x)
	var color := COLORS[of]
	var phase := float(of) * 2.1 + at.x
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in SEGMENTS + 1:
		var s := float(i) / SEGMENTS
		var out := lerpf(NEAREST, far, s)
		var wave := out * 1.9 + _time * DRIFT * 1.9 + phase
		var sway := sin(s * PI) * 0.3
		var mid := nose + away * out + aside * (sin(wave) * sway)
		mid.y += high * s + sin(s * PI) * 0.18 + cos(wave * 0.7) * 0.07 * sin(s * PI)
		# breaks in it drift toward her, so it reads which way it comes from
		var puff := 0.5 + 0.5 * sin(out * 3.4 + _time * DRIFT * 3.4 + phase)
		var ends := smoothstep(0.0, 0.12, s) * smoothstep(1.0, 0.7, s)
		var half := WIDTH * (0.25 + 0.75 * s) * (0.35 + 0.65 * puff)
		_mesh.surface_set_color(Color(color, share * ends * (0.3 + 0.65 * puff)))
		_mesh.surface_add_vertex(mid - aside * half)
		_mesh.surface_set_color(Color(color, share * ends * (0.3 + 0.65 * puff)))
		_mesh.surface_add_vertex(mid + aside * half + Vector3.UP * half * 0.8)
	_mesh.surface_end()
