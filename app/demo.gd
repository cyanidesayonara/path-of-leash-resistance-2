class_name Demo
extends RefCounted
## The free demo (docs/specs/demo.md): three barris of the city, the rest of it
## gray on the metro map. The export preset "Web (demo)" sets the feature tag
## `demo` and leaves the other barris' files out of the build, so there is
## nothing in it to unlock. tools/demo_files.py writes that list from BARRIS.

const TAG := "demo"
const BARRIS: Array[String] = ["gracia", "gotic", "barceloneta"]

static var testing := false


static func on() -> bool:
	return testing or OS.has_feature(TAG)


## The network with only the demo's barris on it: a line runs on past a stop
## that has none, so stamping one still opens the next.
static func cut(net: Progression) -> void:
	for kept: Dictionary in [net.barris, net.items, net.bosses]:
		for at: String in kept.keys():
			if not BARRIS.has(at):
				kept.erase(at)
