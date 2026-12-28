extends TestCase
## The grey-box sounds (docs/specs/pigeons.md, The first sounds): each is
## mono 16-bit, as long as it says, never silent and never clipped.

const TIER := "full"  # a few seconds: the fast tier stays under 30 s


func test_each_sound_is_sound() -> void:
	_check_sound("flutter", SoundSynth.flutter(), SoundSynth.FLUTTER_TIME)
	_check_sound("coo", SoundSynth.coo(), SoundSynth.COO_TIME)
	_check_sound("munch", SoundSynth.munch(), SoundSynth.MUNCH_TIME)
	_check_sound("taut", SoundSynth.taut(), SoundSynth.TAUT_TIME)
	_check_sound("bonk", SoundSynth.bonk(), SoundSynth.BONK_TIME)
	_check_sound("phone_crack", SoundSynth.phone_crack(), SoundSynth.CRACK_TIME)
	_check_sound("telegraph", SoundSynth.telegraph(), SoundSynth.TELEGRAPH_TIME)
	_check_sound("business_done", SoundSynth.business_done(), SoundSynth.BUSINESS_TIME)
	_check_sound("bark", SoundSynth.bark(), SoundSynth.BARK_TIME)
	_check_sound("boule_clink", SoundSynth.boule_clink(), SoundSynth.BOULE_TIME)
	_check_sound("near_miss", SoundSynth.near_miss(), SoundSynth.WHOOSH_TIME)
	_check_sound("goal_chime", SoundSynth.goal_chime(), SoundSynth.GOAL_TIME)
	var calm := SoundSynth.music_calm()
	_check_sound("music_calm", calm, SoundSynth.MUSIC_TIME)
	check_eq(calm.loop_mode, AudioStreamWAV.LOOP_FORWARD, "calm music loops")
	var tens := SoundSynth.music_tension()
	_check_sound("music_tension", tens, SoundSynth.MUSIC_TIME)
	check_eq(tens.loop_mode, AudioStreamWAV.LOOP_FORWARD, "tension music loops")


func test_barri_audio_excitement_rises_with_whirl() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	check_near(BarriAudio.excitement_of(w), 0.0, 1e-3, "calm at rest")
	w.whirls[0].state = WhirlSim.State.WHIRLING
	check_near(BarriAudio.excitement_of(w), 1.0, 1e-3, "max excitement during whirl")


func test_the_same_every_session() -> void:
	var first := SoundSynth.flutter().data
	var again := SoundSynth.flutter().data
	check(first == again, "flutter repeats")
	first = SoundSynth.taut().data
	again = SoundSynth.taut().data
	check(first == again, "taut repeats")


func _check_sound(sound_name: String, w: AudioStreamWAV, seconds: float) -> void:
	check_eq(w.format, AudioStreamWAV.FORMAT_16_BITS, "%s is 16-bit" % sound_name)
	check(not w.stereo, "%s is mono" % sound_name)
	check_eq(w.mix_rate, SoundSynth.RATE, "%s rate" % sound_name)
	var samples := w.data.size() / 2.0
	check_near(samples / SoundSynth.RATE, seconds, 1.0 / SoundSynth.RATE, "%s length" % sound_name)
	var most := 0
	for i in int(samples):
		most = maxi(most, absi(w.data.decode_s16(i * 2)))
	check(most > 32767 * SoundSynth.PEAK * 0.95, "%s is not silent (peak %d)" % [sound_name, most])
	check(most < 32767, "%s does not clip (peak %d)" % [sound_name, most])
