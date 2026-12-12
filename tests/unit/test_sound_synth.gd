extends TestCase
## The grey-box sounds (docs/specs/pigeons.md, The first sounds): each is
## mono 16-bit, as long as it says, never silent and never clipped.


func test_each_sound_is_sound() -> void:
	_check_sound("flutter", SoundSynth.flutter(), SoundSynth.FLUTTER_TIME)
	_check_sound("coo", SoundSynth.coo(), SoundSynth.COO_TIME)
	_check_sound("taut", SoundSynth.taut(), SoundSynth.TAUT_TIME)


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
