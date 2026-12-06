class_name ReplayFiles
extends RefCounted
## Replay files on disk. Every session is saved as LAST when it ends, so a
## bug Santtu hits can be handed over as a file and become a test.

const DIR := "user://replays"
const LAST := "user://replays/last.plr2"


static func save(replay: Replay, path := LAST) -> Error:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_buffer(replay.to_bytes())
	f.close()
	return OK


## Null when the file is missing or not a replay of a known version.
static func read(path: String) -> Replay:
	if not FileAccess.file_exists(path):
		return null
	return Replay.from_bytes(FileAccess.get_file_as_bytes(path))
