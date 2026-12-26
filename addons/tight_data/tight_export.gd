@tool
extends EditorExportPlugin
## Packs each JSON file under data/ without the white space between its
## tokens: a sixth of them, and the web pack is short of room. The text is
## only cut, never parsed, so every number keeps the digits it was written with.

const FROM := "res://data/"
const QUOTE := 0x22
const ESCAPE := 0x5C
const BLANKS: Array[int] = [0x20, 0x09, 0x0A, 0x0D]


func _get_name() -> String:
	return "tight_data"


func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	if not path.begins_with(FROM) or path.get_extension() != "json":
		return
	add_file(path, tight(FileAccess.get_file_as_bytes(path)), false)
	skip()


static func tight(raw: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	var in_text := false
	var escaped := false
	for b in raw:
		if in_text:
			if escaped:
				escaped = false
			elif b == ESCAPE:
				escaped = true
			elif b == QUOTE:
				in_text = false
		elif b in BLANKS:
			continue
		elif b == QUOTE:
			in_text = true
		out.append(b)
	return out
