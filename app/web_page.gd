class_name WebPage
extends RefCounted
## What the page's address asks of the web build, and how results leave it
## (docs/specs/web-release.md). `?mission=gotic_walk&unlock=1` is what
## `--mission=res://data/missions/gotic_walk.json --unlock=1` is on the
## desktop. An address is anybody's to write: only these keys, a name that is
## a file of the game's, or one of the values listed.

const FOLDERS: Dictionary[String, String] = {
	"mission": "res://data/missions/", "playtest": "res://data/playtests/"
}
const VALUES: Dictionary[String, Array] = {
	"players": ["1", "2"],
	"lang": ["en", "ca", "es"],
	"unlock": ["1"],
	"light": ["day", "golden", "dawn", "night"],
	"overlay": ["1"],
	"leash": ["standard", "chain", "bungee"],
}
const RESULTS := "user://playtest/"
const DOWNLOAD := "polr2-%s.zip"


## The options in the address of the page this runs in; none off the web.
static func options() -> Dictionary[String, String]:
	if not OS.has_feature("web"):
		return {}
	var query: Variant = JavaScriptBridge.eval("window.location.search", true)
	return options_from(str(query))


static func options_from(query: String) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	for pair in query.trim_prefix("?").split("&", false):
		var key := pair.get_slice("=", 0)
		var value := pair.trim_prefix(key).trim_prefix("=")
		if FOLDERS.has(key):
			var path := "%s%s.json" % [FOLDERS[key], value]
			if value.is_valid_ascii_identifier() and ResourceLoader.exists(path):
				out[key] = path
		elif VALUES.has(key) and value in VALUES[key]:
			out[key] = value
	if out.has("playtest"):
		out["playtest-out"] = RESULTS + out["playtest"].get_file().get_basename()
	return out


## What the browser and the machine are, for a frame rate to mean something.
static func machine() -> Dictionary[String, String]:
	var size := DisplayServer.window_get_size()
	var out: Dictionary[String, String] = {
		"gpu": RenderingServer.get_video_adapter_name(), "window": "%dx%d" % [size.x, size.y]
	}
	if OS.has_feature("web"):
		out["browser"] = str(JavaScriptBridge.eval("navigator.userAgent", true))
	return out


## Every file in `dir` as one zip; empty when there is nothing to give.
static func zipped(dir: String) -> PackedByteArray:
	var files := DirAccess.get_files_at(dir)
	if files.is_empty():
		return PackedByteArray()
	var path := dir.path_join("results.zip")
	var zip := ZIPPacker.new()
	if zip.open(path) != OK:
		return PackedByteArray()
	for f in files:
		if f.get_extension() == "zip":
			continue
		zip.start_file(f)
		zip.write_file(FileAccess.get_file_as_bytes(dir.path_join(f)))
		zip.close_file()
	zip.close()
	var bytes := FileAccess.get_file_as_bytes(path)
	DirAccess.remove_absolute(path)
	return bytes


## Gives the player the results in `dir` as a download; its file name, or ""
## when there was nothing.
static func hand_over(dir: String) -> String:
	var bytes := zipped(dir)
	if bytes.is_empty():
		return ""
	var file := DOWNLOAD % dir.get_file()
	JavaScriptBridge.download_buffer(bytes, file, "application/zip")
	return file
