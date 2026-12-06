class_name BuildInfo
extends RefCounted
## Which build this is. CI writes `build_label.txt` into an exported build
## (PR number, commit, date); a run from source says "source".

const LABEL_FILE := "res://build_label.txt"


static func label() -> String:
	if not FileAccess.file_exists(LABEL_FILE):
		return "source"
	var text := FileAccess.get_file_as_string(LABEL_FILE).strip_edges()
	return text if text != "" else "source"
