extends TestCase
## The one mute is the Master bus: muting silences every player, music or
## effect, at once. That a saved mute holds from a level's first frame is
## checked by the smoke run in tools/run_tests.sh, which boots a level.


func test_the_mute_is_the_master_bus() -> void:
	var was := AudioMute.is_muted()
	AudioMute.set_muted(true)
	check(AudioMute.is_muted(), "muted")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")), "the Master bus is muted")
	AudioMute.set_muted(false)
	check(not AudioMute.is_muted(), "unmuted")
	AudioMute.set_muted(was)


func test_the_save_keeps_the_mute() -> void:
	var path := "user://test_audio_mute_save.json"
	var saved := SaveProgress.new()
	saved.save_muted(true, path)
	check(SaveProgress.load_save(path).muted, "a saved mute reads back")
	saved.save_muted(false, path)
	check(not SaveProgress.load_save(path).muted, "and so does unmuting")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
