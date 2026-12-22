class_name DogKind
extends RefCounted
## What a dog does differently in her body, by breed (docs/specs/dog-traits.md,
## decision 39). A dog not listed walks as Millie always has and hashes as
## she did, so a walk's golden replays hold. The replay carries every dog and
## every change of dog.

const PLAIN := "mutt"
## pace: her speed and acceleration, times Millie's. holds: planted, nothing
## on a leash moves her.
const KINDS: Dictionary[String, Dictionary] = {
	# PoLR 1 (autoload/game.gd DOGS mochi) has him plant 1.70 times as hard,
	# which moves a planted dog 14 cm in 1 m of cap instead of 22 and nobody
	# would notice: here he does not move. Its pace of 0.84 left the bots
	# short on three of these longer walks; 0.90 finishes them.
	"bulldog": {"pace": 0.9, "holds": true},
}


static func differs(kind: String) -> bool:
	return KINDS.has(kind)


## Gives the dog `kind`'s body; an unknown kind is plain.
static func apply(dog: DogSim, kind: String) -> void:
	var d: Dictionary = KINDS.get(kind, {})
	var pace: float = d.get("pace", 1.0)
	var holds: bool = d.get("holds", false)
	dog.kind = kind if differs(kind) else PLAIN
	dog.pace = pace
	dog.holds = holds
