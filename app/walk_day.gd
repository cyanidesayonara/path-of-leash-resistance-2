class_name WalkDay
extends RefCounted
## What sort of day a walk is walked on (docs/specs/loop.md, Each walk its own
## day), in a word or two for the metro map: "Sunset", "Rain". A plain day at
## noon says nothing.

## A light's word, in the order of LightPreset.NAMES.
const LIGHTS: Dictionary[String, String] = {
	"golden": "Sunset", "dawn": "Early morning", "night": "Night", "cloudy": "Clouds"
}

const SEASONS: Dictionary[String, String] = {"autumn": "Autumn", "winter": "Winter"}

static var _known: Dictionary[String, String] = {}


## The day of the walk at `path`, in English, "" for an ordinary one.
static func of(path: String) -> String:
	if not _known.has(path):
		var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		var d: Dictionary = {}
		if typeof(doc) == TYPE_DICTIONARY:
			d = doc
		_known[path] = says(d)
	return _known[path]


## The one thing worth knowing before a mission is picked: its festival, or its
## weather, or its time of year, or its hour.
static func says(mission: Dictionary) -> String:
	if str(mission.get("festival", "")) != "":
		return "Festival"
	if str(mission.get("weather", "clear")) == "rain":
		return "Rain"
	if mission.has("wind"):
		return "Wind"
	if SEASONS.has(str(mission.get("season", ""))):
		return SEASONS[str(mission["season"])]
	return LIGHTS.get(str(mission.get("light", "day")), "")
