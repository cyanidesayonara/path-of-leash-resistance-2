class_name Bosses
extends RefCounted
## The bosses a mission record can name (docs/specs/bosses.md), and the
## anchors each needs in its layout.

const ANCHORS: Dictionary[String, Array] = {
	"gull": [GullSim.ANCHOR, GullSim.SEA_ANCHOR],
	"gegant": [GegantBossSim.ANCHOR],
	"gat": [GatSim.ANCHOR],
	"drac": [DracSim.ANCHOR, DracSim.COLUMN],
	"sweeper": [],
}


## Why `kind` cannot be fought in `layout`, or "".
static func missing(kind: String, layout: Layout) -> String:
	if not ANCHORS.has(kind):
		return "unknown boss %s" % kind
	for a: String in ANCHORS[kind]:
		if not layout.anchors.has(a):
			return "no anchor %s in the layout for boss %s" % [a, kind]
	return ""


## The mission's boss, or null.
static func of(m: Mission, pairs: int) -> BossSim:
	match m.boss:
		"gull":
			return GullSim.new(m.boss_layout, pairs)
		"gegant":
			return GegantBossSim.new(m.boss_layout, pairs)
		"gat":
			return GatSim.new(m.boss_layout, pairs)
		"drac":
			return DracSim.new(m.boss_layout, pairs)
		"sweeper":
			return SweeperSim.new(m, pairs)
	return null
