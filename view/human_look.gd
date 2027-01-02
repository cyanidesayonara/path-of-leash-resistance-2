class_name HumanLook
extends RefCounted
## What your human looks like (docs/specs/your-human.md): one choice from
## each part, kept as {part: index}. A save holds the indexes, so options are
## only ever added at the end of a list, never moved or taken out.

const HAIRS: Array[String] = ["mop", "bun", "crop", "curls", "ponytail", "bob", "long", "bald"]
const HAIR_NAMES: Array[String] = [
	"Bed hair", "Bun", "Short", "Curls", "Ponytail", "Bob", "Long", "Bald"
]
const FACE_NAMES: Array[String] = ["Broad", "Fine"]
const HEIGHT_NAMES: Array[String] = ["Tiny", "Small", "Medium", "Tall", "Towering"]
const HEIGHTS: Array[float] = [0.84, 0.92, 1.0, 1.08, 1.17]  # of the sculpt's
const BUILD_NAMES: Array[String] = ["Thin", "Slim", "Medium", "Sturdy", "Big"]
const BUILDS: Array[float] = [0.8, 0.9, 1.0, 1.16, 1.34]
const HEAD_NAMES: Array[String] = ["Little", "Just right", "Large"]
const HEADS: Array[float] = [0.88, 1.0, 1.13]
const GLASSES_NAMES: Array[String] = ["None", "Round", "Square"]

const SKINS: Array[Color] = [
	Color("#eab08c"),
	Color("#a5694a"),
	Color("#fad6b8"),
	Color("#cf9468"),
	Color("#8a5a3e"),
	Color("#63422f"),
]
const HAIR_COLORS: Array[Color] = [
	Color("#7a4526"),
	Color("#2a1d20"),
	Color("#4a2e1c"),
	Color("#b5532a"),
	Color("#dcb266"),
	Color("#b4b4ba"),
	Color("#1f9e99"),
	Color("#d9628c"),
]
const TOPS: Array[String] = ["hoodie", "tee", "striped", "sweater", "shirt", "jacket"]
const TOP_NAMES: Array[String] = [
	"Hoodie", "T-shirt", "Striped T-shirt", "Sweater", "Plaid shirt", "Jacket"
]
const BOTTOMS: Array[String] = ["jeans", "sweats", "shorts", "skirt"]
const BOTTOM_NAMES: Array[String] = ["Jeans", "Sweatpants", "Shorts", "Skirt"]
const TOP_COLORS: Array[Color] = [
	Color("#3d73c7"),
	Color("#8a3f5c"),
	Color("#c94c42"),
	Color("#428f70"),
	Color("#ebb338"),
	Color("#8557a8"),
	Color("#e6e0d6"),
	Color("#333842"),
]
const PANTS: Array[Color] = [
	Color("#454b66"),
	Color("#6a5d50"),
	Color("#2e4270"),
	Color("#8f7a55"),
	Color("#26262b"),
	Color("#7d4040"),
]
const SHOES: Array[Color] = [
	Color("#f4efe3"),
	Color("#e8c15a"),
	Color("#29292e"),
	Color("#b84d3d"),
	Color("#7a5738"),
	Color("#4f9d8f"),
]
const CANS: Array[Color] = [
	Color("#2c2f38"),
	Color("#ece6da"),
	Color("#d9583f"),
	Color("#4f7fc0"),
	Color("#f0b429"),
]
## What goes with a choice and is not one: eyes with the hair, soles and
## socks with the shoes.
const IRISES: Array[Color] = [
	Color("#4f7f8c"),
	Color("#6b3f1d"),
	Color("#6b4a2a"),
	Color("#5b7d4a"),
	Color("#4a7fa8"),
	Color("#66757d"),
	Color("#6b3f1d"),
	Color("#4f7f8c"),
]
const SOLES: Array[Color] = [
	Color("#d9583f"),
	Color("#f1ece2"),
	Color("#f1ece2"),
	Color("#f1ece2"),
	Color("#d8c8a8"),
	Color("#f1ece2"),
]
const SOCKS: Array[Color] = [
	Color("#f0b429"),
	Color("#1fc9b7"),
	Color("#e8604c"),
	Color("#f6f2e8"),
	Color("#4f7fc0"),
	Color("#f0b429"),
]
## The reel tells two players apart, so it is nobody's to choose.
const REELS: Array[Color] = [Color("#ffb020"), Color("#1fc9b7")]

## The parts in the order they are chosen; `face` ones are looked at close. What is
## `usual` is the first, or the one named.
const PARTS: Array[Dictionary] = [
	{"id": "height", "label": "Height", "names": HEIGHT_NAMES, "face": false, "usual": 2},
	{"id": "build", "label": "Build", "names": BUILD_NAMES, "face": false, "usual": 2},
	{"id": "head", "label": "Head", "names": HEAD_NAMES, "face": false, "usual": 1},
	{"id": "hair", "label": "Hair", "names": HAIR_NAMES, "face": true},
	{"id": "hair_color", "label": "Hair color", "colors": HAIR_COLORS, "face": true},
	{"id": "face", "label": "Face", "names": FACE_NAMES, "face": true},
	{"id": "skin", "label": "Skin", "colors": SKINS, "face": true},
	{"id": "glasses", "label": "Glasses", "names": GLASSES_NAMES, "face": true},
	{"id": "cans", "label": "Headphones", "colors": CANS, "face": true},
	{"id": "top", "label": "Top", "names": TOP_NAMES, "face": false},
	{"id": "top_color", "label": "Top color", "colors": TOP_COLORS, "face": false},
	{"id": "bottoms", "label": "Bottoms", "names": BOTTOM_NAMES, "face": false},
	{"id": "pants", "label": "Bottoms color", "colors": PANTS, "face": false},
	{"id": "shoes", "label": "Shoes", "colors": SHOES, "face": false},
]

## What a part was called in older saves.
const ONCE: Dictionary[String, String] = {"top_color": "hoodie", "pants": "trousers"}

## What the two players' humans wear now, in the walk and in every film. The
## session sets it from the save (app/session_humans.gd).
static var worn: Array[Dictionary] = [usual(0), usual(1)]


## Who a player's human is until somebody chooses: the series' own him, and
## the second player's her with a bun.
static func usual(who: int) -> Dictionary:
	var out := {}
	for part in PARTS:
		out[part["id"]] = part.get("usual", 0)
	if posmod(who, 2) == 1:
		for id: String in [
			"hair", "hair_color", "face", "skin", "cans", "top_color", "pants", "shoes"
		]:
			out[id] = 1
	return out


static func count(id: String) -> int:
	var part := _part(id)
	var options: Array = part.get("names", part.get("colors", []))
	return options.size()


static func _part(id: String) -> Dictionary:
	for part in PARTS:
		if part["id"] == id:
			return part
	return {}


## A saved look, checked part by part: what is missing or makes no sense is
## as usual.
static func valid(raw: Variant, who: int) -> Dictionary:
	var out := usual(who)
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var saved: Dictionary = raw
	for id: String in out:
		var v: Variant = saved.get(id, saved.get(ONCE.get(id, id)))
		if typeof(v) != TYPE_INT and typeof(v) != TYPE_FLOAT:
			continue
		var at := int(str(v).to_float())
		if at >= 0 and at < count(id):
			out[id] = at
	return out


## A new person, never the one who was there.
static func rolled(was: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var out := was.duplicate()
	while out == was:
		for id: String in out:
			out[id] = rng.randi_range(0, count(id) - 1)
		if rng.randf() < 0.6:
			out["glasses"] = 0  # most people see well enough to look at a phone
	return out


## A look as HumanBody paints it.
static func paints(look: Dictionary, who: int) -> Dictionary:
	var hair: int = look["hair_color"]
	var shoe: int = look["shoes"]
	return {
		"tall": HEIGHTS[_at(look, "height")],
		"broad": BUILDS[_at(look, "build")],
		"head": HEADS[_at(look, "head")],
		"hair_style": HAIRS[_at(look, "hair")],
		"face": _at(look, "face"),
		"glasses": _at(look, "glasses"),
		"skin": SKINS[_at(look, "skin")],
		"hair": HAIR_COLORS[hair],
		"iris": IRISES[hair],
		"top": TOPS[_at(look, "top")],
		"bottoms": BOTTOMS[_at(look, "bottoms")],
		"jacket": TOP_COLORS[_at(look, "top_color")],
		"pants": PANTS[_at(look, "pants")],
		"shoes": SHOES[shoe],
		"sole": SOLES[shoe],
		"sock": SOCKS[shoe],
		"cans": CANS[_at(look, "cans")],
		"reel": REELS[posmod(who, REELS.size())],
	}


## What `look` has for a part; a short list of somebody's own has the usual for the rest.
static func _at(look: Dictionary, id: String) -> int:
	var i: int = look.get(id, _part(id).get("usual", 0))
	return i
