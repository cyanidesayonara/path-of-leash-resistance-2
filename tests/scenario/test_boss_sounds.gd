extends TestCase
## A boss fight as heard (docs/specs/bosses.md, What it sounds like): every
## sound is a sound, every attack is announced, and no two sound alike.

const TIER := "bouts"
const LONGEST := 150 * SimClock.HZ


func test_every_sound_is_made_and_none_twice() -> void:
	var seen: Dictionary[int, String] = {}
	var make := BossAudio.makers()
	for key in make:
		var w: AudioStreamWAV = make[key].call()
		var most := 0
		for i in range(0, w.data.size(), 2):
			most = maxi(most, absi(w.data.decode_s16(i)))
		check(most > 32767 * SoundSynth.PEAK * 0.95, "%s is not silent (%d)" % [key, most])
		check(most < 32767, "%s does not clip" % key)
		check(w.get_length() < 9.0, "%s is short (%.1f s)" % [key, w.get_length()])
		var h := hash(w.data)
		check(not seen.has(h), "%s is not %s over again" % [key, seen.get(h, "")])
		seen[h] = key


## An ear alone should know when each blow lands.
func test_a_warning_lasts_as_long_as_what_it_warns_of() -> void:
	var whistle := BossSynth.mark().get_length()
	check_near(whistle, GullSim.MARK_TIME + GullSim.DIVE_TIME, 0.02, "down with the gull")
	check_near(BossSynth.inhale().get_length(), GullSim.WARN_TIME, 0.02, "then the wind")
	check_near(BossSynth.gralla().get_length(), GegantBossSim.AIM_TIME, 0.02, "then he runs")
	check_near(BossSynth.wind_up().get_length(), GegantBossSim.WARN_TIME, 0.02, "then he spins")
	check_near(GatSynth.growl().get_length(), GatSim.SWAT_TIME, 0.02, "then the paw")
	check_near(GatSynth.lash().get_length(), GatSim.WARN_TIME, 0.02, "then the tail")
	var chatter := GatSynth.chatter().get_length()
	check_near(chatter, GatSim.CROUCH_TIME + GatSim.LEAP_TIME, 0.02, "down with the cat")
	check_near(DracSynth.gurgle().get_length(), DracSim.AIM_TIME, 0.02, "then he spits")
	check_near(DracSynth.snuffle().get_length(), DracSim.SCENT_TIME, 0.02, "then he runs")
	var turn := TAU / GegantBossSim.DANCE_OMEGA
	check_near(BossSynth.tune().get_length(), turn * 2.0, 0.02, "two turns of the dance a tune")


func test_the_gull_is_heard_from_the_first_ring_to_the_last_sandwich() -> void:
	var w := _bout("la_gavina")
	var bot := GullBot.new(w)
	var said := _listen(w, bot.next)
	for key: String in BossAudio.GULL.values():
		if key != "thump":  # she only lands when she misses
			check(said.has(key), "%s was heard" % key)
	check(said.has("flap"), "and her wings, holding on")
	check(said.count("flap") > 4, "for as long as she does (%d)" % said.count("flap"))


func test_the_giant_is_heard_too() -> void:
	var w := _bout("el_gegant")
	var bot := GegantBossBot.new(w)
	var said := _listen(w, bot.next)
	for key: String in BossAudio.GEGANT.values():
		check(said.has(key), "%s was heard" % key)
	check(said.has("step"), "his feet")
	check_eq(said.count("tune"), said.count("ask"), "a tune a dance")


func test_the_cat_is_heard_too() -> void:
	var w := _bout("el_gat")
	var bot := GatBot.new(w)
	var said := _listen(w, bot.next)
	for key: String in BossAudio.GAT.values():
		check(said.has(key), "%s was heard" % key)
	check(said.has("pad"), "his feet")


func test_the_salamander_is_heard_too() -> void:
	var w := _bout("el_drac")
	var bot := DracBot.new(w)
	var said := _listen(w, bot.next)
	for key: String in BossAudio.DRAC.values():
		check(said.has(key), "%s was heard" % key)
	check(said.has("tap"), "his feet")


func test_a_dog_who_does_nothing_hears_what_it_costs() -> void:
	var w := _bout("la_gavina")
	var idle := func() -> InputFrame: return InputFrame.make(Vector2.ZERO)
	var said := _listen(w, idle)
	var hits := w.boss.hits[0]
	check(hits > 0, "she lands on them")
	check_eq(said.count("crack"), hits, "a crack a hit")


func test_the_music_knows() -> void:
	var w := _bout("la_gavina")
	check(BarriAudio.excitement_of(w) > 0.5, "a fight is not a stroll")
	var g: GullSim = w.boss
	g.state = GullSim.State.MARK
	g.timer = 0.2
	check_near(BarriAudio.excitement_of(w), 1.0, 1e-3, "all of it as the ring fills")
	g.state = GullSim.State.SETTLED
	check_near(BarriAudio.excitement_of(w), 0.0, 1e-3, "and home in peace")


func _listen(w: SimWorld, next: Callable) -> Array[String]:
	var ears := BossAudio.new()
	ears.bind(w)
	while w.mission.state == MissionSim.State.PLAYING and w.tick < LONGEST:
		var frame: InputFrame = next.call()
		w.step([frame])
		ears.update(SimClock.DT)
	var said := ears.played.duplicate()
	ears.free()
	return said


func _bout(id: String) -> SimWorld:
	var got := MissionFiles.load_mission("res://data/bosses/%s.json" % id, DataReader.new())
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, 1, lay)
	w.start_mission(m)
	return w
