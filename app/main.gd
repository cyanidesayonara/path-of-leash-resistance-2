extends Node
## Boot: maps input, then hands over to the session, or to a playtest of a
## feel card (`--playtest=<card.json> --playtest-out=<dir>`, tools/play.py).
## The only scene file; everything else is built from code and data
## (ARCHITECTURE.md rule 8).

## What this build can do, for tools/play.py (`--capabilities=<file>`).
const CAPABILITIES := {"playtest": 1}


func _ready() -> void:
	add_child(QuitGuard.new())
	InputSetup.install()
	UiTheme.install()
	AudioBuses.ensure()
	print("PoLR 2 %s" % ProjectSettings.get_setting("application/config/version"))
	var opts := Session.command_line_options()
	if opts.has("capabilities"):
		var f := FileAccess.open(opts["capabilities"], FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(CAPABILITIES))
			f.close()
		get_tree().quit()
		return
	if opts.has("playtest"):
		var card := PlaytestCard.read(opts["playtest"])
		for e in card.errors:
			printerr("playtest: ", e)
		if card.items.is_empty():
			get_tree().quit(1)
			return
		var out_dir: String = opts.get("playtest-out", "")
		if OS.has_feature("web"):
			DirAccess.make_dir_recursive_absolute(out_dir)
		var runner := PlaytestRunner.new(card, out_dir)
		add_child(runner)
		if OS.has_feature("web"):
			runner.on_the_web()
		return
	add_child(Session.new())
