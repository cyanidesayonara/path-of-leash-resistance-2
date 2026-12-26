class_name PlaytestCard
extends RefCounted
## A feel card played inside the game (docs/specs/playtest.md): its items,
## their results so far and the cursor on the hub. Written by tools/play.py
## as card.json; the results go back as results.json after every verdict.

## Options a card may set; never an output path or a drive.
const ALLOWED_OPTIONS: Array[String] = [
	"title",
	"layout",
	"players",
	"seed",
	"overlay",
	"camera",
	"replay",
	"lens",
	"gi",
	"outline",
	"view",
	"mission",
	"part",
	"unlock",
	"light",
	"lang",
	"leash",
	"save",
]
## Options naming a file: res:// or user:// only, never a disk or network path.
const PATH_OPTIONS: Array[String] = ["layout", "replay", "mission", "save"]
## One letter alone, or before a note, after a try. Matches play.py's answer().
const LETTERS: Dictionary[String, String] = {"p": "pass", "f": "fail", "s": "skip", "r": "retry"}
const PLAYED: Array[String] = ["pass", "fail", "skip"]


class Item:
	extends RefCounted
	var do_text := ""
	var expect := ""
	var no_game := false
	var options: Dictionary[String, String] = {}
	var result := ""  # pass, fail, skip; "" not played
	var note := ""
	var replay := ""  # file name in the results folder
	## How smoothly it ran (FrameMeter.report); empty when not measured.
	var frames := {}
	## Moments flagged during its tries, kept across retries: replay (file
	## name), tick, seconds, from (seconds, where the last 20 s start), note.
	var flags: Array[Dictionary] = []


var title := ""
var build := ""
var items: Array[Item] = []
var errors: Array[String] = []
var cursor := 0
## What it was played on (WebPage.machine).
var machine: Dictionary[String, String] = {}
## Moments flagged in free play, as Item.flags.
var free_flags: Array[Dictionary] = []


static func read(path: String) -> PlaytestCard:
	if not FileAccess.file_exists(path):
		var card := PlaytestCard.new()
		card.errors.append("no card at %s" % path)
		return card
	return parse(FileAccess.get_file_as_string(path))


## A card from card.json text; errors are collected, never fatal.
static func parse(text: String) -> PlaytestCard:
	var card := PlaytestCard.new()
	var json := JSON.new()  # an instance: a bad card prints no engine error
	var doc: Variant = json.data if json.parse(text) == OK else null
	if typeof(doc) != TYPE_DICTIONARY:
		card.errors.append("card.json is not an object")
		return card
	var d: Dictionary = doc
	card.title = _text(d, "title")
	card.build = _text(d, "build")
	var list: Variant = d.get("items", [])
	if typeof(list) != TYPE_ARRAY:
		card.errors.append("items is not a list")
		return card
	var raw_items: Array = list
	for raw: Variant in raw_items:
		if typeof(raw) != TYPE_DICTIONARY:
			card.errors.append("an item is not an object")
			continue
		var r: Dictionary = raw
		var it := Item.new()
		it.do_text = _text(r, "do")
		it.expect = _text(r, "expect")
		var no_game: Variant = r.get("no_game", false)
		it.no_game = typeof(no_game) == TYPE_BOOL and no_game == true
		var opts: Variant = r.get("options", [])
		if typeof(opts) == TYPE_ARRAY:
			var opt_list: Array = opts
			it.options = parse_options(opt_list, card.errors)
		card.items.append(it)
	if card.items.is_empty():
		card.errors.append("the card has no items")
	return card


## `--key=value` strings to a dictionary, allowed keys only.
static func parse_options(list: Array, problems: Array[String] = []) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	for raw: Variant in list:
		if typeof(raw) != TYPE_STRING:
			problems.append("an option is not text")
			continue
		var opt: String = raw
		if not opt.begins_with("--") or not opt.contains("="):
			problems.append("not an option: %s" % opt)
			continue
		var kv := opt.trim_prefix("--").split("=", true, 1)
		if kv[0] not in ALLOWED_OPTIONS:
			problems.append("option not allowed in a card: %s" % opt)
			continue
		if (
			kv[0] in PATH_OPTIONS
			and not (kv[1].begins_with("res://") or kv[1].begins_with("user://"))
		):
			problems.append("a card's paths stay in the game's folders: %s" % opt)
			continue
		out[kv[0]] = kv[1]
	return out


## [result, note] from one line after a try. Enter passes; p, f, s, r alone
## or before a note pass, fail, skip or retry. Any other text is a note
## without a result, ["note", text]: a note may say what went wrong, so it
## never passes by itself. ["", ""] when retry is not on offer.
static func answer(text: String, retry := true) -> Array[String]:
	var line := text.strip_edges()
	if line == "":
		return ["pass", ""]
	var head := line.get_slice(" ", 0)
	var key := head.to_lower()
	if head.length() == 1 and LETTERS.has(key):
		var result: String = LETTERS[key]
		if result == "retry" and not retry:
			return ["", ""]
		return [result, line.substr(1).strip_edges()]
	return ["note", line]


## The result for a note typed on its own: exactly p, f, s or r, or the
## whole word. "" for anything else, Enter included, so neither a reflex nor
## a sentence answers it ("fine, it was the layout" is not a fail). Matches
## play.py's note_result().
static func note_result(text: String, retry := true) -> String:
	var word := text.strip_edges().to_lower()
	for result: String in ["pass", "fail", "skip", "retry"]:
		if (word == result or word == result.left(1)) and (retry or result != "retry"):
			return result
	return ""


## Index of the first item without a result, or -1.
func next_unplayed() -> int:
	for i in items.size():
		if items[i].result == "":
			return i
	return -1


func all_played() -> bool:
	return next_unplayed() == -1


func move_cursor(step: int) -> void:
	if not items.is_empty():
		cursor = posmod(cursor + step, items.size())


## Sets an item's verdict and puts the cursor on the next unplayed item.
func record(index: int, result: String, note: String, replay := "") -> void:
	if index < 0 or index >= items.size() or result not in PLAYED:
		return
	var it := items[index]
	it.result = result
	it.note = note
	it.replay = replay
	var nxt := next_unplayed()
	cursor = nxt if nxt != -1 else index


## A flagged moment for item `index`, or for free play when it is -1.
func add_flag(index: int, flag: Dictionary) -> void:
	if index == -1:
		free_flags.append(flag)
	elif index >= 0 and index < items.size():
		items[index].flags.append(flag)


## How many moments item `index` (or free play, -1) has flagged.
func flag_count(index: int) -> int:
	if index == -1:
		return free_flags.size()
	return items[index].flags.size() if index >= 0 and index < items.size() else 0


func results_json() -> String:
	var out: Array[Dictionary] = []
	for it in items:
		var row := {"result": it.result, "note": it.note, "replay": it.replay, "flags": it.flags}
		if not it.frames.is_empty():
			row["frames"] = it.frames
		out.append(row)
	var doc := {"title": title, "items": out, "free_flags": free_flags}
	if not machine.is_empty():
		doc["machine"] = machine
	return JSON.stringify(doc, "  ")


## Takes back what results_json wrote on an earlier visit, if it was this
## card's; the cursor goes to the first item not played.
func restore(text: String) -> void:
	var json := JSON.new()
	var doc: Variant = json.data if json.parse(text) == OK else null
	if typeof(doc) != TYPE_DICTIONARY:
		return
	var d: Dictionary = doc
	var list: Variant = d.get("items", [])
	if d.get("title", "") != title or typeof(list) != TYPE_ARRAY:
		return
	var rows: Array = list
	if rows.size() != items.size():
		return
	for i in rows.size():
		if typeof(rows[i]) != TYPE_DICTIONARY:
			continue
		var r: Dictionary = rows[i]
		var it := items[i]
		it.result = _text(r, "result") if _text(r, "result") in PLAYED else ""
		it.note = _text(r, "note")
		it.replay = _text(r, "replay")
		it.frames = _dictionary(r.get("frames"))
		it.flags = _dictionaries(r.get("flags"))
	free_flags = _dictionaries(d.get("free_flags"))
	cursor = maxi(next_unplayed(), 0)


static func _dictionary(v: Variant) -> Dictionary:
	var out := {}
	if typeof(v) == TYPE_DICTIONARY:
		out = v
	return out


static func _dictionaries(v: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if typeof(v) == TYPE_ARRAY:
		var list: Array = v
		for one: Variant in list:
			if typeof(one) == TYPE_DICTIONARY:
				out.append(_dictionary(one))
	return out


func write_results(path: String) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(results_json() + "\n")
	f.close()
	return OK


static func _text(d: Dictionary, key: String) -> String:
	var v: Variant = d.get(key, "")
	if typeof(v) != TYPE_STRING:
		return ""
	var s: String = v
	return s
