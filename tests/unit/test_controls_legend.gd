extends TestCase
## The key bar names the keys the game listens to: it said Shift planted long
## after Space did.


func test_the_key_bar_names_the_real_keys() -> void:
	var words: Dictionary[String, String] = {
		"plant": "plant", "run": "sprint", "sniff": "sniff", "mark": "mark", "dig": "dig"
	}
	var bar := KeyNames.fill(ControlsLegend.TEXT)
	for word in words:
		var key := OS.get_keycode_string(InputSetup.KEYS_P1[words[word]])
		check(bar.contains("%s %s" % [key, word]), "%s: %s" % [word, key])
