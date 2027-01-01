class_name SimWorld
extends RefCounted
## The whole simulation: pure data stepped at a fixed rate. Owns every pair
## and every per-system RNG. The view reads it; nothing writes to it except
## step() with the tick's inputs (ARCHITECTURE.md rules 2 and 3).

## Each pair after the first starts this far from the layout's spawns.
const PAIR_OFFSET := Vector3(1.5, 0.0, 0.0)
## Pairs at most (two-pair couch co-op, ROADMAP M2).
const MAX_PAIRS := 2
## Kept for tests that check the cap hold share directly (RopeCap.HOLD_KEPT).
const CAP_HOLD_KEPT := RopeCap.HOLD_KEPT

var tick := 0
var world_seed := 0
var dogs: Array[DogSim] = []
var humans: Array[HumanSim] = []
## One per human: ropes[i] joins dogs[i] to humans[i].
var ropes: Array[RopeSim] = []
var tugs: Array[TugSim] = []
var whirls: Array[WhirlSim] = []
## Telegraphed autopilot per human (docs/specs/human-autopilot.md).
var autopilots: Array[HumanAutopilot] = []
## Leash on leash (RopeCross): null with fewer than two ropes.
var cross: RopeCross
## Two-leash couch co-op tricks (CoopSim); null in solo play.
var coop: CoopSim
## The mission being played (start_mission); null in a free walk.
var mission: MissionSim
## Each pair's combo (docs/specs/combos.md); one per human, free walks too.
var combos: Array[ComboSim] = []
## Sniff, mark and dig (docs/specs/dog-business.md); null without a layout.
var business: DogBusiness
var rng_crowd: SimRng
## Food dropped in the street (SnackSim); null where there is none.
var snacks: SnackSim
## Floating L-E-A-S-H letters (LeashLettersSim); null where there are none.
var letters: LeashLettersSim
## Something lost under a patch of loose earth; null where there are none.
var buried: BuriedFind
## The layout's pigeons (docs/specs/pigeons.md); null when it has no flock spots.
var flock: PigeonSim
## Moving traffic hazards (docs/specs/hazards.md); null when the layout has none.
var hazards: HazardSim
## The funicular beside the walk (docs/specs/tibidabo.md); null without one. It
## runs by the tick alone, so it is not in the state hash.
var funicular: Funicular
## The firecrackers across the street (docs/specs/badalona.md); null without.
var traca: TracaSim
## The domino tables (docs/specs/santa-coloma.md); null without any.
var domino: DominoSim
## The train on its bank (docs/specs/badalona.md), by the tick alone as the
## funicular is; null without one.
var train: CoastTrain
## The muralist (docs/specs/sant-adria.md); null where nobody paints.
var spray: SpraySim
var wind: WindSim  ## null on a still day
var skater: SkaterSim
var chairs: ChairTower
var bell: BellRopeSim
## The wave over the seawall; null where a layout has none.
var wave: WaveSim
## The colla that rehearses (docs/specs/tarragona.md); null where none does.
var pinya: PinyaSim
## Sees humans past corners they were pulled round.
var way_round: WayRound
## The kite over the beach; null where a layout has none.
var kite: KiteSim
## The boars of the forest; null where a layout has none.
var boars: BoarSim
## Street pests (docs/specs/street-pests.md); null where a layout has none.
var pests: PestSim
## The bollards that rise; null where a layout has none.
var pilones: PilonaSim
## Pedestrians and other dog walkers (docs/specs/people.md); null when none.
var crowd: CrowdSim
## Who rides and runs by, and stops for you; null where nobody does.
var riders: RiderSim
## Petanca court (docs/specs/el-barri.md); null when the layout has none.
var petanca: PetancaSim
## El Gegant set piece (docs/specs/festa-de-gracia.md); null when absent.
var gegant: GegantSim
## The big-heads who go with the giants at the Festa Major; null otherwise.
var capgrossos: CapgrosSim
## The devils and the Dimoni on the night he burns (docs/specs/cremada.md); null else.
var cremada: CremadaSim
## The boss of the mission being played, if it has one (docs/specs/bosses.md).
var boss: BossSim
## Castellers human tower (PoLR 1 catalogue #3); null when absent.
var castellers: CastellersSim
## Every pair's leash kind (LeashKind; use_leash before the first step).
var leash := LeashKind.STANDARD
## What bodies collide with; empty without a layout.
var solids: Array[Solid] = []
var rope_obstacles := RopeObstacles.new()
## The solids by where they stand, for bodies' collisions (Collide).
var solid_grid := SolidGrid.new()
var _bodies: Array[Vector4] = []
## Where each dog stood at the start of this step, for her speed over it
## (DogBusiness); scratch, rewritten every step.
var _was := PackedVector3Array()


## Without a layout the dogs stand at the origin on an empty plane and there
## are no humans (unit tests of the core). With one, each pair starts at the
## spawn_dog and spawn_human anchors and the human wants the route_* anchors.
func _init(seed_value: int, players: int, layout: Layout = null) -> void:
	world_seed = seed_value
	rng_crowd = SimRng.for_system(seed_value, "crowd")
	for i in players:
		dogs.append(DogSim.new())
	if layout == null:
		return
	solids = PilonaSim.own(layout.solids)
	rope_obstacles = RopeObstacles.from_solids(solids)
	solid_grid = SolidGrid.new(solids)
	solid_grid.sea = layout.sea
	rope_obstacles.sea = layout.sea
	if not PilonaSim.none_in(solids):
		pilones = PilonaSim.new(solids, solid_grid, rope_obstacles, players)
	way_round = WayRound.new(solid_grid)
	business = DogBusiness.new(solids, players)
	if "snack" in layout.anchor_kinds.values():
		snacks = SnackSim.new(layout, players)
	if LeashLettersSim.has_in(layout):
		letters = LeashLettersSim.new(layout, players)
	if BuriedFind.has_in(solids):
		buried = BuriedFind.new(business, SimRng.for_system(seed_value, "buried"))
	var spots := PigeonSim.spots_of(layout)
	if not spots.is_empty():
		flock = PigeonSim.new(spots, SimRng.for_system(seed_value, "pigeons"))
	var h_routes := HazardSim.routes_of(layout)
	if not h_routes.is_empty():
		hazards = HazardSim.new(h_routes, players)
	var stops := Funicular.stops_of(layout)
	if not stops.is_empty():
		funicular = Funicular.new(stops)
	var string := TracaSim.ends_of(layout)
	if not string.is_empty():
		traca = TracaSim.new(string, players)
	var tables := DominoSim.tables_of(layout)
	if not tables.is_empty():
		domino = DominoSim.new(tables, players)
	var cloud := SpraySim.spots_of(layout)
	if not cloud.is_empty():
		spray = SpraySim.new(cloud, players)
	var skated := SkaterSim.ends_of(layout)
	if not skated.is_empty():
		skater = SkaterSim.new(skated, players)
	var stacked := ChairTower.spot_of(layout)
	if not stacked.is_empty():
		chairs = ChairTower.new(stacked[0], players)
		chairs.find_post(rope_obstacles)
	var rung := BellRopeSim.spot_of(layout)
	if not rung.is_empty():
		bell = BellRopeSim.new(rung[0])
		bell.find_post(rope_obstacles)
	var washed := WaveSim.ground_of(layout)
	if washed.has_area():
		wave = WaveSim.new(washed, players)
	var tower := PinyaSim.spot_of(layout)
	if not tower.is_empty():
		pinya = PinyaSim.new(tower[0], players)
	var sky := KiteSim.spots_of(layout)
	if not sky.is_empty():
		kite = KiteSim.new(sky, players)
	var herd := BoarSim.round_of(layout)
	if not herd.is_empty():
		boars = BoarSim.new(herd, players)
	var pest_defs := PestSim.spawns_of(layout)
	if not pest_defs.is_empty():
		pests = PestSim.new(pest_defs, players)
	var line := CoastTrain.ends_of(layout)
	if not line.is_empty():
		train = CoastTrain.new(line)
	var c_defs := CrowdSim.routes_of(layout)
	if not c_defs.is_empty():
		crowd = CrowdSim.new(c_defs)
	var r_defs := RiderSim.routes_of(layout)
	if not r_defs.is_empty():
		riders = RiderSim.new(r_defs)
	var court := PetancaSim.court_of(layout)
	if court.size() == 2:
		petanca = PetancaSim.new(court[0], court[1])
	var g_route := GegantSim.route_of(layout)
	if not g_route.is_empty():
		gegant = GegantSim.new(g_route)
	var c_spot := CastellersSim.spot_of(layout)
	if not c_spot.is_empty():
		castellers = CastellersSim.new(c_spot[0])
	var route := layout.route("route")
	for i in players:
		dogs[i].position = layout.anchor("spawn_dog") + PAIR_OFFSET * i
		var h := HumanSim.new()
		var wanted: Array[Vector3] = []
		for p in route:
			wanted.append(p + PAIR_OFFSET * i)
		h.start(layout.anchor("spawn_human") + PAIR_OFFSET * i, wanted)
		humans.append(h)
		h.fit_hand(rope_obstacles)
		var rope := RopeSim.new()
		rope.reset(dogs[i].collar(), h.hand())
		ropes.append(rope)
		tugs.append(TugSim.new())
		whirls.append(WhirlSim.new())
		autopilots.append(HumanAutopilot.new(SimRng.for_system(seed_value, "human_%d" % i)))
	HumanMoodSim.bind_world(self, layout)
	var total_ropes := ropes.size() + (crowd.ropes.size() if crowd != null else 0)
	if total_ropes > 1:
		cross = RopeCross.new(total_ropes)
	if players > 1:
		coop = CoopSim.new(players)
	_new_combos()


## Gives every pair's rope `kind`'s numbers (LeashKind) before tick 0; an
## unknown kind is standard. The replay carries it, as it does the seed.
func use_leash(kind: String) -> void:
	assert(tick == 0, "a leash is chosen before the walk starts")
	leash = kind if LeashKind.known(kind) else LeashKind.STANDARD
	for i in ropes.size():
		LeashKind.apply(ropes[i], leash)
		tugs[i].reset(ropes[i].rest)


## Makes dog `i` a `kind` (DogKind), before a step; the replay records it.
func set_dog(i: int, kind: String) -> void:
	if i < dogs.size():
		DogKind.apply(dogs[i], kind)
		if i < ropes.size():
			ropes[i].ducks = dogs[i].ducks
		if business != null:
			business.dig_rate[i] = dogs[i].digs


## One fixed step. `inputs[i]` is player i's intent for this tick.
func step(inputs: Array[InputFrame]) -> void:
	_was.resize(dogs.size())
	for i in dogs.size():
		_was[i] = dogs[i].position
	for i in dogs.size():
		if i < ropes.size():
			DogLeap.try(dogs[i], inputs[i], solid_grid, humans[i].hand(), ropes[i].rest)
		dogs[i].step(inputs[i], SimClock.DT)
		dogs[i].collide(solid_grid, SimClock.DT)
	for i in humans.size():
		if boss != null and (boss.holds(i) or boss.filmed() or boss.slides(i)):
			continue
		var tug_busy := (
			i < tugs.size()
			and tugs[i].state != TugSim.Conv.CALM
			and tugs[i].state != TugSim.Conv.GRACE
		)
		var busy := (i < whirls.size() and whirls[i].is_active()) or tug_busy
		busy = busy or humans[i].water >= SwimSea.DEEP  # no time for a phone
		way_round.step(humans[i], tick, mission != null and mission.all_done())
		var ap := autopilots[i]
		var before := humans[i].position
		if not ap.step(humans[i], rope_obstacles, solid_grid, busy, SimClock.DT):
			humans[i].step(SimClock.DT, solid_grid)
			ap.sidestep(humans[i], rope_obstacles, solid_grid, SimClock.DT)
			ap.check_bump(humans[i], before, rope_obstacles, SimClock.DT)
		if i < dogs.size():
			Herding.step(dogs[i], humans[i], ap, self, before, SimClock.DT)
	if flock != null:
		flock.step(dogs, humans, SimClock.DT)
	if hazards != null:
		hazards.step(dogs, humans, SimClock.DT, crowd)
	if traca != null:
		traca.step(self, SimClock.DT)
	if domino != null:
		domino.step(self, SimClock.DT)
	if spray != null:
		spray.step(self)
	if skater != null:
		skater.step(self)
	if chairs != null:
		chairs.step(self)
	if bell != null:
		bell.step(self)
	if wave != null:
		wave.step(self)
	if pinya != null:
		pinya.step(self)
	if pilones != null:
		pilones.step(self)
	if kite != null:
		kite.step(self)
	if boars != null:
		boars.step(self)
	if pests != null:
		pests.step(self, SimClock.DT)
	if crowd != null:
		crowd.step(SimClock.DT)
		crowd.minds.step(self, SimClock.DT)
	if riders != null:
		riders.step(self, SimClock.DT)
	if petanca != null:
		petanca.step(dogs, SimClock.DT)
	if gegant != null:
		gegant.step(dogs, humans, ropes, SimClock.DT)
	if capgrossos != null:
		capgrossos.step(self, SimClock.DT)
	if cremada != null:
		cremada.step(self, SimClock.DT)
	if boss != null:
		boss.step(self, SimClock.DT)
	if castellers != null:
		castellers.step(dogs, SimClock.DT)
	if wind != null:
		wind.step(self)
	_fill_bodies()
	for i in ropes.size():
		_step_rope(i, inputs[i])
	if crowd != null:
		crowd.step_ropes(rope_obstacles, _bodies, dogs)
	if cross != null:
		var all_ropes: Array[RopeSim] = []
		all_ropes.append_array(ropes)
		if crowd != null:
			all_ropes.append_array(crowd.ropes)
		cross.step(all_ropes)
	if business != null or pests != null:
		for i in dogs.size():
			Barking.step(self, i, inputs[i], SimClock.DT)
	if business != null:
		for i in dogs.size():
			var moved := dogs[i].position - _was[i]
			var speed := Vector2(moved.x, moved.z).length() / SimClock.DT
			var wants := inputs[i] if dogs[i].water < SwimSea.DEEP else InputFrame.new()
			business.step(i, dogs[i].position, speed, wants, SimClock.DT)
			Digging.step(self, i, wants, speed, SimClock.DT)
	if snacks != null:
		snacks.step(dogs)
	if letters != null:
		letters.step(dogs, humans)
	if buried != null:
		buried.step()
	HumanMoodSim.step_all(self, inputs, SimClock.DT)
	if coop != null:
		coop.step(self, SimClock.DT)
	tick += 1
	if mission != null:
		mission.step(self)
	for c in combos:
		# a test may take the ropes away to try the bodies alone
		if c.pair < ropes.size():
			c.step(self, SimClock.DT)


## Starts `m` at tick 0: every pair at the mission's start, side by side,
## each human wanting its route (docs/specs/missions.md).
## `part` is where a boss lost to is met again (docs/specs/bosses.md, rule 7).
func start_mission(m: Mission, part := 1) -> void:
	for i in dogs.size():
		var wanted: Array[Vector3] = []
		for p in m.route:
			wanted.append(p + PAIR_OFFSET * i)
		humans[i].start(m.start_human + PAIR_OFFSET * i, wanted)
		dogs[i].position = m.start_dog + PAIR_OFFSET * i
		dogs[i].velocity = Vector3.ZERO
		autopilots[i].reset_all()
		reset_leash(i)
	capgrossos = null
	if gegant != null and m.festival != "":
		gegant.court()
		capgrossos = CapgrosSim.new(gegant, dogs.size())
	cremada = null
	if m.festival == CremadaSim.KIND:
		cremada = CremadaSim.new(m.layout, dogs.size())
		crowd = CrowdSim.new(CrowdSim.routes_of(m.layout, true))
	if boss != null:
		boss.leave(self)
	boss = Bosses.of(m, dogs.size())
	if boss != null:
		boss.start_at(part)
		boss.place(self)
	if boss is GegantBossSim:
		gegant = null  # he has left the parade
		capgrossos = null
	if m.quiet:
		_empty_streets()
	var pest_defs := PestSim.spawns_of(m.layout) if m.layout != null else ([] as Array[Dictionary])
	pests = (
		null
		if m.quiet or m.lessons or boss != null or pest_defs.is_empty()
		else PestSim.new(pest_defs, dogs.size())
	)
	wind = null
	if m.wind != Vector3.ZERO:
		wind = WindSim.new(m.wind, SimRng.for_system(world_seed, "wind"))
	if coop != null:
		coop = CoopSim.new(dogs.size())
	mission = MissionSim.new(m, self)
	_new_combos()


## Nobody is up yet: no walkers, no traffic.
func _empty_streets() -> void:
	crowd = null
	riders = null
	hazards = null
	pests = null
	cross = RopeCross.new(ropes.size()) if ropes.size() > 1 else null


## A fresh combo per pair: the score starts at nothing with each walk.
func _new_combos() -> void:
	combos.clear()
	for i in humans.size():
		combos.append(ComboSim.new(i, self))


## Lays pair i's leash straight from collar to hand on its full reel, the
## hand turned towards the dog so the leash does not start through the
## human, and calms its tug and whirl: after a teleport (the drive's test API). A yank's
## eased reel and a whirl's free rope would otherwise outlive the moment that
## set them (found by review of the soak branch).
func reset_leash(i: int) -> void:
	var rope := ropes[i]
	var scolding := i < autopilots.size() and autopilots[i].mood.is_scolding()
	rope.rest = tugs[i].base_rest if tugs[i].state == TugSim.Conv.YANK or scolding else rope.rest
	rope.whirl = false
	rope.free_slip = 0.0
	rope.let_go = false
	rope.heave = 0.0
	rope.lift = 0.0
	humans[i].juggle_up = 0.0
	humans[i].aim_hand(dogs[i].position)
	humans[i].fit_hand(rope_obstacles)
	rope.reset(dogs[i].collar(), humans[i].hand())
	tugs[i].reset(rope.rest)
	whirls[i].reset()
	if i < autopilots.size():
		autopilots[i].reset()


## Upright body cylinders Vector4(x, top_y, z, radius) for rope clearance:
## dogs first (index matches pair i), then humans.
func _fill_bodies() -> void:
	_bodies.clear()
	for d in dogs:
		var p := d.position
		_bodies.append(Vector4(p.x, p.y + DogSim.HEIGHT, p.z, RopeSim.DOG_BODY_RADIUS))
	for h in humans:
		var p := h.position
		_bodies.append(Vector4(p.x, p.y + HumanSim.HEIGHT, p.z, RopeSim.HUMAN_BODY_RADIUS))
	if crowd != null:
		crowd.append_bodies(_bodies)
	if riders != null:
		riders.append_bodies(_bodies)
	if pests != null:
		pests.append_bodies(_bodies)
	if gegant != null:
		gegant.append_bodies(_bodies)
	if capgrossos != null:
		capgrossos.append_bodies(_bodies)
	if cremada != null:
		cremada.append_bodies(_bodies)
	if boss != null:
		boss.append_bodies(_bodies)


## The rope follows both ends, whirl or tug runs, then the stretch cap holds
## both ends within reach using effective masses.
func _step_rope(i: int, intent: InputFrame) -> void:
	var dog := dogs[i]
	var human := humans[i]
	var rope := ropes[i]
	var tug := tugs[i]
	var whirl := whirls[i]
	human.follow_leash(rope.points, SimClock.DT)
	human.fit_hand(rope_obstacles)
	rope.step(dog.collar(), human.hand(), rope_obstacles, _bodies, i, dogs.size() + i)
	if boss != null and boss.holds(i):
		tug.hang(dog, intent)
		RopeCap.hold(dog, human, rope, tug, whirl, solid_grid)
		boss.carry(human)
		return
	tug.slip = boss.slip(i) if boss != null else 0.0
	if tug.slip > 0.0:
		whirl.reset()
		tug.step(dog, human, rope, intent, rope_obstacles, solid_grid, SimClock.DT)
		RopeCap.hold(dog, human, rope, tug, whirl, solid_grid)
		return
	var strain := WhirlSim.dog_strains(dog, intent, rope)
	var drop := intent.held(InputFrame.Act.PLANT)
	whirl.pair_id = i
	whirl.step(human, rope, tug, strain, rope_obstacles, solid_grid, SimClock.DT, drop, boss, pests)
	if pests != null:
		pests.flush_saves(autopilots)
	if whirl.hard_hit and i < autopilots.size():
		autopilots[i].trigger_fall(human)
	var fallen := i < autopilots.size() and autopilots[i].is_fallen()
	if not whirl.is_active():
		var yanking := tug.state == TugSim.Conv.YANK
		tug.step(dog, human, rope, intent, rope_obstacles, solid_grid, SimClock.DT, fallen)
		if yanking and tug.state == TugSim.Conv.GRACE and dog.immovable() and not fallen:
			autopilots[i].stumble_to(human, dog.position)
	if dog.gallop > 0.0 and rope.stretch >= 1.0:
		if dog.gallop >= DogSim.GALLOP_HAULS and not whirl.is_active() and not fallen:
			autopilots[i].stumble_to(human, dog.position, HumanAutopilot.HAUL_LURCH)
		dog.gallop = 0.0
	RopeCap.hold(dog, human, rope, tug, whirl, solid_grid)
	var pulling := strain and not whirl.is_active() and tug.tension >= TugSim.PATIENCE_HARD
	RopeLift.step(rope, rope_obstacles, pulling)


func _cap_body(dog: DogSim, human: HumanSim, move: Vector3, by: float) -> float:
	return RopeCap.move_body(dog, human, move, by, solid_grid)


## SHA-256 over every piece of state in a fixed order. Equal hashes mean
## equal worlds: the basis of replays, snapshots and determinism tests.
func state_hash() -> String:
	var buf := StreamPeerBuffer.new()
	buf.put_64(tick)
	buf.put_64(rng_crowd.get_state())
	for d in dogs:
		d.write_state(buf)
	for h in humans:
		h.write_state(buf)
	for r in ropes:
		r.write_state(buf)
	for t in tugs:
		t.write_state(buf)
	for w in whirls:
		w.write_state(buf)
	for ap in autopilots:
		ap.write_state(buf)
	if flock != null:
		flock.write_state(buf)
	if hazards != null:
		hazards.write_state(buf)
	if traca != null:
		traca.write_state(buf)
	if domino != null:
		domino.write_state(buf)
	if spray != null:
		spray.write_state(buf)
	if skater != null:
		skater.write_state(buf)
	if chairs != null:
		chairs.write_state(buf)
	if bell != null:
		bell.write_state(buf)
	if wave != null:
		wave.write_state(buf)
	if pinya != null:
		pinya.write_state(buf)
	if pilones != null:
		pilones.write_state(buf)
	if kite != null:
		kite.write_state(buf)
	if boars != null:
		boars.write_state(buf)
	if pests != null:
		pests.write_state(buf)
	if crowd != null:
		crowd.write_state(buf)
	if riders != null:
		riders.write_state(buf)
	if petanca != null:
		petanca.write_state(buf)
	if gegant != null:
		gegant.write_state(buf)
	if capgrossos != null:
		capgrossos.write_state(buf)
	if cremada != null:
		cremada.write_state(buf)
	if boss != null:
		boss.write_state(buf)
	if castellers != null:
		castellers.write_state(buf)
	if cross != null:
		cross.write_state(buf)
	if coop != null and coop.has_activity():
		coop.write_state(buf)
	if business != null:
		business.write_state(buf)
	if snacks != null:
		snacks.write_state(buf)
	if letters != null:
		letters.write_state(buf)
	if buried != null:
		buried.write_state(buf)
	if wind != null:
		wind.write_state(buf)
	if mission != null:
		mission.write_state(buf)
	for c in combos:
		c.write_state(buf)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(buf.data_array)
	return ctx.finish().hex_encode()
