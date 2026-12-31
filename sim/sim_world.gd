class_name SimWorld
extends RefCounted
## The whole simulation: pure data stepped at a fixed rate. Owns every pair
## and every per-system RNG. The view reads it; nothing writes to it except
## step() with the tick's inputs (ARCHITECTURE.md rules 2 and 3).

## Each pair after the first starts this far from the layout's spawns.
const PAIR_OFFSET := Vector3(1.5, 0.0, 0.0)
## Pairs at most (two-pair couch co-op, ROADMAP M2).
const MAX_PAIRS := 2
## A dog whose cap move a solid takes back past this share loses her speed:
## circling the bollard her leash winds on, she would wind it past its cap.
const CAP_HOLD_KEPT := 0.5
## A cap move shorter than this can say nothing of a solid: 50 m out a
## single-precision position keeps about 4 micrometers, so a move of one
## rounds away and read as taken back whole, which took the dog's speed every
## few steps of a hard pull (backlog 19b, the `pull_far` scenario: pulled
## back 1 m in four seconds). 1 mm stays hundreds of steps of rounding clear.
const CAP_HOLD_MIN := 0.001  # m
## The cap can take a body several steps up a stair in one tick, and feet that
## skip a step end up under the rest of them: so it goes no further at once.
const CAP_STRIDE := 0.3  # m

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
## The mission being played (start_mission); null in a free walk.
var mission: MissionSim
## Each pair's combo (docs/specs/combos.md); one per human, free walks too.
var combos: Array[ComboSim] = []
## Sniff, mark and dig (docs/specs/dog-business.md); null without a layout.
var business: DogBusiness
var rng_crowd: SimRng
## Food dropped in the street (SnackSim); null where there is none.
var snacks: SnackSim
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
## The bollards that rise; null where a layout has none.
var pilones: PilonaSim
## Pedestrians and other dog walkers (docs/specs/people.md); null when none.
var crowd: CrowdSim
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
	var line := CoastTrain.ends_of(layout)
	if not line.is_empty():
		train = CoastTrain.new(line)
	var c_defs := CrowdSim.routes_of(layout)
	if not c_defs.is_empty():
		crowd = CrowdSim.new(c_defs)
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
	if crowd != null:
		crowd.step(SimClock.DT)
		crowd.minds.step(self, SimClock.DT)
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
		crowd.step_ropes(rope_obstacles, _bodies)
	if cross != null:
		var all_ropes: Array[RopeSim] = []
		all_ropes.append_array(ropes)
		if crowd != null:
			all_ropes.append_array(crowd.ropes)
		cross.step(all_ropes)
	if business != null:
		for i in dogs.size():
			var moved := dogs[i].position - _was[i]
			var speed := Vector2(moved.x, moved.z).length() / SimClock.DT
			Barking.step(self, i, inputs[i], SimClock.DT)
			var wants := inputs[i] if dogs[i].water < SwimSea.DEEP else InputFrame.new()
			business.step(i, dogs[i].position, speed, wants, SimClock.DT)
			Digging.step(self, i, wants, speed, SimClock.DT)
	if snacks != null:
		snacks.step(dogs)
	HumanMoodSim.step_all(self, inputs, SimClock.DT)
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
	wind = null
	if m.wind != Vector3.ZERO:
		wind = WindSim.new(m.wind, SimRng.for_system(world_seed, "wind"))
	mission = MissionSim.new(m, self)
	_new_combos()


## Nobody is up yet: no walkers, no traffic.
func _empty_streets() -> void:
	crowd = null
	hazards = null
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
		_hold_cap(dog, human, rope, tug, whirl)
		boss.carry(human)
		return
	tug.slip = boss.slip(i) if boss != null else 0.0
	if tug.slip > 0.0:
		whirl.reset()
		tug.step(dog, human, rope, intent, rope_obstacles, solid_grid, SimClock.DT)
		_hold_cap(dog, human, rope, tug, whirl)
		return
	var strain := WhirlSim.dog_strains(dog, intent, rope)
	var drop := intent.held(InputFrame.Act.PLANT)
	whirl.step(human, rope, tug, strain, rope_obstacles, solid_grid, SimClock.DT, drop, boss)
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
	_hold_cap(dog, human, rope, tug, whirl)
	var pulling := strain and not whirl.is_active() and tug.tension >= TugSim.PATIENCE_HARD
	RopeLift.step(rope, rope_obstacles, pulling)


## The stretch cap holds both ends within reach using effective masses.
func _hold_cap(dog: DogSim, human: HumanSim, rope: RopeSim, tug: TugSim, whirl: WhirlSim) -> void:
	var over := RopeEnds.over_cap(rope)
	if over <= 0.0:
		return
	# On the ground plane (RopeEnds.cap): bodies stand on their own floors.
	# Each end takes at most its reach (RopeEnds.reach), and a body its move
	# pushes into a solid (a dog against the bollard her leash wraps) takes
	# less: what one end cannot take goes to the other, so the cap holds
	# unless both ends are pinned (found by the soak, docs/specs/soak.md).
	# Whirling or flung, the human takes it all first: the dog is the anchor
	# the human swings from, and the whirl closes its orbit again (WhirlSim).
	# Were it the dog, each lap would reel her in by the orbit's swing in rope
	# length, faster than she can run it back, and a fling away from her would
	# drag her after it (PR 15 playtest: pulled back to the post).
	# Riding over a snag box (RopeSim.lift) the rope's path grows by the box's
	# height at once: the human takes that too, or the release would pull
	# back the dog it frees.
	var first_human := whirl.is_active() or rope.lift > 0.0
	var share := (
		0.0 if first_human or dog.immovable() else RopeEnds.cap_share(tug.dog_mass, tug.human_mass)
	)
	var reach_d := RopeEnds.reach(rope, 0)
	var want_d := minf(over * share, reach_d)
	var got_d := _cap_body(dog, null, RopeEnds.cap_end(rope, 0, want_d), want_d)
	var want_h := minf(over - got_d, RopeEnds.reach(rope, 1))
	var got_h := _cap_body(null, human, RopeEnds.cap_end(rope, 1, want_h), want_h)
	# An anchor stays put: what a flung human or lifted rope cannot take, the
	# rope slides off (let_go), never the dog. While whirling, a dog sprinting
	# away still meets the cap once the orbiting human cannot absorb the stretch.
	var anchor := whirl.state == WhirlSim.State.FLUNG or rope.lift > 0.0 or dog.immovable()
	var more := 0.0 if anchor else minf(over - got_d - got_h, reach_d - want_d)
	if more > 0.0:
		got_d += _cap_body(dog, null, RopeEnds.cap_end(rope, 0, more), more)
	# What neither end could take is stretch the grips hold between them: the
	# tension is past what friction holds, so next step the rope slides.
	rope.let_go = over - got_d - got_h > RopeSim.LET_GO_OVER


## Moves one body (the dog or the human) by `move`, collides it, and returns
## how much of `by` the move still takes off the rope after the collision.
func _cap_body(dog: DogSim, human: HumanSim, move: Vector3, by: float) -> float:
	var m2 := move.length_squared()
	if m2 < 1e-12:
		return 0.0
	var before := dog.position if dog != null else human.position
	var strides := maxi(ceili(sqrt(m2) / CAP_STRIDE), 1)
	for _i in strides:
		if dog != null:
			dog.position += move / strides
			dog.collide(solid_grid)
		else:
			human.position += move / strides
			human.collide(solid_grid)
	var after := dog.position if dog != null else human.position
	var moved := Vector3(after.x - before.x, 0.0, after.z - before.z)
	var kept := clampf(moved.dot(move) / m2, 0.0, 1.0)
	if dog != null and kept < CAP_HOLD_KEPT and m2 >= CAP_HOLD_MIN * CAP_HOLD_MIN:
		# Pinned by the leash against what it winds on, she goes no further.
		dog.velocity = Vector3.ZERO
	return by * kept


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
	if crowd != null:
		crowd.write_state(buf)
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
	if business != null:
		business.write_state(buf)
	if snacks != null:
		snacks.write_state(buf)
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
