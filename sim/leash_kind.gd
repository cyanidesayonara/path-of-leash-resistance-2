class_name LeashKind
extends RefCounted
## Leash types as play styles (docs/specs/leash-types.md). Each is a set of
## RopeSim numbers; "standard" is RopeSim's own constants, so a standard
## walk hashes as it always did. The kind is a session option (--leash=),
## carried by the replay.

const STANDARD := "standard"
## reel m, stiffness stretched and compressed, the stretch cap, the
## horizontal velocity kept per step.
const KINDS: Dictionary[String, Dictionary] = {
	"standard":
	{
		"rest": RopeSim.REST,
		"k_stretched": RopeSim.K_STRETCHED,
		"k_compressed": RopeSim.K_COMPRESSED,
		"stretch_cap": RopeSim.STRETCH_CAP,
		"damping": RopeSim.DAMPING,
	},
	# short, stiff and heavy: no give, and it settles at once
	"chain":
	{
		"rest": 4.0,
		"k_stretched": 1.0,
		"k_compressed": 0.12,
		"stretch_cap": 1.03,
		"damping": 0.88,
	},
	# soft and long-reaching: it stores the pull and gives it back
	"bungee":
	{
		"rest": 4.5,
		"k_stretched": 0.35,
		"k_compressed": 0.05,
		"stretch_cap": 1.6,
		"damping": 0.97,
	},
}


static func ids() -> Array[String]:
	var out: Array[String] = []
	for k: String in KINDS:
		out.append(k)
	return out


static func known(kind: String) -> bool:
	return KINDS.has(kind)


## Sets the rope's numbers for `kind`; an unknown kind is standard.
static func apply(rope: RopeSim, kind: String) -> void:
	var d: Dictionary = KINDS.get(kind, KINDS[STANDARD])
	var rest: float = d["rest"]
	var k_s: float = d["k_stretched"]
	var k_c: float = d["k_compressed"]
	var cap: float = d["stretch_cap"]
	var damp: float = d["damping"]
	rope.rest = rest
	rope.k_stretched = k_s
	rope.k_compressed = k_c
	rope.stretch_cap = cap
	rope.damping = damp
