class_name Words
extends RefCounted
## What a player reads, in their language (docs/specs/languages.md). The
## game is written in English; `data/words/*.json` holds each line's Catalan
## and Spanish beside it: {"English": ["Catalan", "Spanish"]}, "=" for a name
## that stays as it is. A Label, Button or Label3D with a whole line of the
## table as its text is translated by the engine; a line put together from
## parts asks `t` for each part first.

const DIR := "res://data/words"
const FILES: Array[String] = ["menus", "play", "dogs", "goals"]
## The languages a player can pick, by their own names.
const LANGS: Dictionary[String, String] = {"en": "English", "ca": "Català", "es": "Español"}
## A made-up language for the tests: every line in marks, so a line without
## them never came from the table.
const TEST_LANG := "eo"
const OPEN := "⟦"
const SHUT := "⟧"

static var _table: Dictionary[String, PackedStringArray] = {}
static var _installed := false


static func t(line: String) -> String:
	return String(TranslationServer.translate(line))


## Speaks `lang` from here on; "" is the system's, English when the game
## does not have it.
static func use(lang: String) -> void:
	var to := lang if lang != "" else OS.get_locale_language()
	if not LANGS.has(to) and to != TEST_LANG:
		to = "en"
	if to != "en":
		_install()
	if TranslationServer.get_locale() != to:
		TranslationServer.set_locale(to)


## Every line, with its Catalan and its Spanish.
static func table() -> Dictionary[String, PackedStringArray]:
	if not _table.is_empty():
		return _table
	for file in FILES:
		var doc: Variant = JSON.parse_string(
			FileAccess.get_file_as_string("%s/%s.json" % [DIR, file])
		)
		if typeof(doc) != TYPE_DICTIONARY:
			push_error("words: %s is not a table" % file)
			continue
		var lines: Dictionary = doc
		for en: String in lines:
			var pair: Array = lines[en]
			var both := PackedStringArray()
			for v: Variant in pair:
				both.append(en if str(v) == "=" else str(v))
			_table[en] = both
	return _table


static func _install() -> void:
	if _installed:
		return
	_installed = true
	var ca := Translation.new()
	ca.locale = "ca"
	var es := Translation.new()
	es.locale = "es"
	var made_up := Translation.new()
	made_up.locale = TEST_LANG
	var lines := table()
	for en in lines:
		ca.add_message(en, lines[en][0])
		es.add_message(en, lines[en][1])
		made_up.add_message(en, OPEN + en + SHUT)
	for each: Translation in [ca, es, made_up]:
		TranslationServer.add_translation(each)
