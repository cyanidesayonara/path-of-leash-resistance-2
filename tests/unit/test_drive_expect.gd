extends TestCase
## A drive's expect step (DriveExpect, backlog T11) reads a path in the
## state a `state` step records and judges it. That a failing expect makes
## the drive exit with code 1 is tests/tools/test_drive_expects.py's.

const STATE := {
	"tick": 240,
	"mission": {"state": 2, "cracks": [1], "stars": 0},
	"autopilots": [{"phone_broken": false, "bumps": 3}],
	"ropes": [{"stretch": 0.25}],
}


func test_a_path_walks_dictionaries_and_arrays() -> void:
	check_eq(DriveExpect.lookup(STATE, "autopilots.0.bumps"), [true, 3], "array index then key")
	check_eq(DriveExpect.lookup(STATE, "mission.cracks.0"), [true, 1], "key then index")
	check_eq(DriveExpect.lookup(STATE, "tick"), [true, 240], "a top-level key")
	check_eq(
		DriveExpect.lookup(STATE, "autopilots.1.bumps"), [false, null], "an index past the end"
	)
	check_eq(DriveExpect.lookup(STATE, "autopilots.x"), [false, null], "a key into an array")
	check_eq(DriveExpect.lookup(STATE, "tick.more"), [false, null], "past a leaf")
	check_eq(DriveExpect.lookup(STATE, "nope"), [false, null], "a missing key")


func test_each_condition_judges() -> void:
	check_eq(DriveExpect.judge(3, {"is": 3.0}), "", "numbers compare as numbers")
	check_eq(DriveExpect.judge(false, {"is": false}), "", "a bool")
	check_eq(DriveExpect.judge(snappedf(0.3, 0.001), {"is": 0.3}), "", "a rounded float")
	check(DriveExpect.judge(false, {"is": 0}) != "", "a bool is not a number")
	check(DriveExpect.judge(3, {"is": 4}).contains("expected 4"), "says what was expected")
	check_eq(DriveExpect.judge(3, {"not": 4}), "", "not")
	check(DriveExpect.judge(3, {"not": 3}) != "", "not fails on equal")
	check_eq(DriveExpect.judge(0.25, {"min": 0.2, "max": 0.3}), "", "within min and max")
	check(DriveExpect.judge(0.25, {"max": 0.2}).contains("at most"), "over max")
	check(DriveExpect.judge(0.25, {"min": 0.3}).contains("at least"), "under min")
	check(DriveExpect.judge("x", {"min": 1}).contains("not a number"), "min on a string")
	check(DriveExpect.judge(3, {}).contains("no condition"), "a step with no condition fails")


func test_a_check_reports_tick_value_and_why() -> void:
	var ok := DriveExpect.check(
		STATE, {"path": "mission.cracks.0", "min": 1, "note": "bonk cracks"}
	)
	check_eq(ok["ok"], true, "passes")
	check_eq(ok["tick"], 240, "at the state's tick")
	check_eq(ok["note"], "bonk cracks", "keeps the note")
	var bad := DriveExpect.check(STATE, {"path": "autopilots.0.phone_broken", "is": true})
	check_eq(bad["ok"], false, "fails")
	check_eq(bad["got"], false, "with the value it found")
	check(str(bad["why"]).contains("expected true"), "and why")
	var missing := DriveExpect.check(STATE, {"path": "mission.nope", "is": 1})
	check(str(missing["why"]).contains("no mission.nope"), "a missing path fails, by name")


func test_a_drive_that_cannot_make_its_folder_does_not_open() -> void:
	# a WSL bash once handed Godot a /mnt/c/... folder it could not write,
	# and the drive ran on to a null-file script error at its end
	var blocker := "user://test_drive_blocker"
	var f := FileAccess.open(blocker, FileAccess.WRITE)
	check(f != null, "the blocking file was made")
	if f == null:
		return
	f.store_string("a file where the drive's folder would go")
	f.close()
	var d := Drive.open("res://tools/drives/test_street.json", blocker.path_join("out"))
	check(d == null, "no drive without its folder")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(blocker))
