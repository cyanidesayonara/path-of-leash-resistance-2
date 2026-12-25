class_name DogKind
extends RefCounted
## What a dog does differently in her body, by breed (docs/specs/dog-traits.md,
## decision 39). A dog not listed walks as Millie always has and hashes as
## she did, so a walk's golden replays hold. The replay carries every dog and
## every change of dog.

const PLAIN := "mutt"
## pace: her speed and acceleration, times Millie's. holds: planted, nothing
## on a leash moves her. heft: how hard she is to move on a leash, and girth:
## her width, both times Millie's. ducks: she goes under what has room
## beneath it (KindRecord.under), and her leash after her.
## runs: she gathers a gallop and takes as long to lose it (DogSim.gallop).
## leaps: she clears low things at a sprint (DogLeap). herds: her human gives
## way to her (Herding). digs: how much faster than Millie, and anywhere
## (Digging). barks: she can (Barking). loved: people stop for her
## (CrowdMinds).
const KINDS: Dictionary[String, Dictionary] = {
	# PoLR 1 (autoload/game.gd DOGS mochi) has him plant 1.70 times as hard,
	# which moves a planted dog 14 cm in 1 m of cap instead of 22 and nobody
	# would notice: here he does not move. Its pace of 0.84 left the bots
	# short on three of these longer walks; 0.90 finishes them.
	"bulldog": {"pace": 0.9, "holds": true},
	# PoLR 1's tito: speed 1.10, mass 0.45, gap 0.57. Its plant_mult 0.35 on
	# top would leave him unable to hold La Gavina, and every dog can win.
	"chihuahua": {"pace": 1.1, "heft": 0.45, "girth": 0.57, "ducks": true},
	# PoLR 1's pipa: speed and acceleration 1.20, plant 0.55. The speed is
	# in the run-up and the weak plant is the skid at the end of it.
	"galgo": {"runs": true},
	# PoLR 1's bruna: herd 1.45. There the leash leads and hers leads more;
	# here the leash is a rope, so she does it as a sheepdog does.
	"gos": {"herds": true},
	# PoLR 1's duna clears a bench from standing. Her speed of 1.12 and her
	# plant of 0.72 stay behind: one difference each.
	"podenco": {"leaps": true},
	# PoLR 1's perla: dig_mult 1.9, "digs anything up". Her lighter body and
	# weaker plant stay behind.
	"ratonero": {"digs": 1.9},
	# Pep and Lola are not in PoLR 1; Santtu picked theirs.
	"corgi": {"barks": true},
	"bichon": {"loved": true},
}


static func differs(kind: String) -> bool:
	return KINDS.has(kind)


## Gives the dog `kind`'s body; an unknown kind is plain.
static func apply(dog: DogSim, kind: String) -> void:
	var d: Dictionary = KINDS.get(kind, {})
	var pace: float = d.get("pace", 1.0)
	var holds: bool = d.get("holds", false)
	var heft: float = d.get("heft", 1.0)
	var girth: float = d.get("girth", 1.0)
	var ducks: bool = d.get("ducks", false)
	var runs: bool = d.get("runs", false)
	dog.kind = kind if differs(kind) else PLAIN
	dog.pace = pace
	dog.holds = holds
	dog.heft = heft
	dog.radius = DogSim.RADIUS * girth
	dog.ducks = ducks
	dog.runs = runs
	dog.gallop = 0.0
	dog.leaps = d.get("leaps", false)
	dog.air_left = 0.0
	dog.herds = d.get("herds", false)
	dog.digs = d.get("digs", 1.0)
	dog.dug = 0.0
	dog.barks = d.get("barks", false)
	dog.mouthing = false
	dog.breath = 0.0
	dog.loved = d.get("loved", false)
