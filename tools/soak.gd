extends SceneTree
## The long soak (docs/specs/soak.md, Sizes): every layout, a range of seeds,
## one and two pairs. Prints one line per run and a total; a breach saves the
## run's replay next to the summary so `--replay=` plays it in the game.
## Run through tools/soak.sh, which splits the seeds over processes.
##   godot --headless --path . -s tools/soak.gd -- --from=1 --to=50 --seconds=120 --out=<dir>
## Exit code 1 on any breach.

const LAYOUTS := "res://data/layouts"


func _initialize() -> void:
	var first := 1
	var last := 50
	var seconds := 120.0
	var out := "user://soak"
	for arg in OS.get_cmdline_user_args():
		var kv := arg.trim_prefix("--").split("=", true, 1)
		if kv.size() != 2:
			continue
		match kv[0]:
			"from":
				first = kv[1].to_int()
			"to":
				last = kv[1].to_int()
			"seconds":
				seconds = kv[1].to_float()
			"out":
				out = kv[1]
	var broken := 0
	var runs := 0
	for path in _layouts():
		var r := DataReader.new()
		var layout := LayoutFiles.load_layout(path, r)
		if not r.errors.is_empty():
			printerr("soak: %s does not load: %s" % [path, r.errors])
			broken += 1
			continue
		var id := path.get_file().get_basename()
		for world_seed in range(first, last + 1):
			for pairs: int in [1, 2]:
				broken += _one(layout, id, world_seed, pairs, seconds, out)
				runs += 1
	print("soak: %d runs, %d with a breach" % [runs, broken])
	quit(1 if broken > 0 else 0)


func _one(
	layout: Layout, id: String, world_seed: int, pairs: int, seconds: float, out: String
) -> int:
	var t0 := Time.get_ticks_msec()
	var s := Soak.new(world_seed, pairs, seconds)
	s.run(layout, id)
	var cov: Array[String] = []
	for k in Soak.COVERAGE:
		cov.append("%s %d" % [k, s.coverage[k]])
	print(
		(
			"soak %s seed %d pairs %d: %d ms, %s"
			% [id, world_seed, pairs, Time.get_ticks_msec() - t0, ", ".join(cov)]
		)
	)
	if s.breaches.is_empty():
		return 0
	var file := "%s/%s_s%d_p%d.plr2" % [out, id, world_seed, pairs]
	var err := ReplayFiles.save(s.replay, file)
	for b in s.breaches:
		print("BREACH %s" % b)
	print("  replay: %s (%s)" % [file, error_string(err)])
	return 1


func _layouts() -> Array[String]:
	var paths: Array[String] = []
	for f in DirAccess.get_files_at(LAYOUTS):
		if f.ends_with(".json"):
			paths.append("%s/%s" % [LAYOUTS, f])
	paths.sort()
	return paths
