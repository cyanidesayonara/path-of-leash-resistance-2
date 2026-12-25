class_name SessionDogs
extends RefCounted
## Which dogs a Session walks: the save's, or the options', and the picker
## that changes them (docs/specs/dog-picker.md). A change lands in the walk
## it was made over, and the recording keeps it.


## Puts the dogs on: --dog and --dog2 first, then the save's. A replay
## brings its own.
static func dress(sess: Session, opts: Dictionary[String, String]) -> void:
	sess.view.vfx = sess.dog_vfx
	if sess.layout != null:
		SessionCast.start(sess, SessionUi.layout_path_of(sess))
	SessionLessons.mount(sess)
	if sess.playback != null:
		follow(sess)
		return
	var saved := sess.progress if sess.progress != null else SaveProgress.new()
	wear(sess, opts["dog"] if opts.has("dog") else saved.dog_breed, 0)
	if sess.world.dogs.size() > 1:
		wear(sess, opts["dog2"] if opts.has("dog2") else saved.dog_breed_2, 1)


## Makes dog `who` a `id`, in her looks, her body and the recording.
static func wear(sess: Session, id: String, who: int) -> String:
	var breed := sess.view.set_breed(id, who)
	sess.world.set_dog(who, breed)
	if sess.recording != null:
		sess.recording.record_dog(sess.world.tick, who, breed)
	return breed


## The changes of dog a replay holds for the next tick.
static func follow(sess: Session) -> void:
	for d in sess.playback.change_dogs(sess.world):
		var breed: String = d["kind"]
		var who: int = d["pair"]
		sess.view.set_breed(breed, who)


## The nine, as the picker shows them. A dog neither met nor first is a
## stranger to that player, and says only where to look (`hint`); with no
## save, nobody is.
static func cast(saved: SaveProgress = null) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var hints: Dictionary[String, String] = {}
	for d in CastFiles.all(DataReader.new()):
		hints[str(d["id"])] = d["hint"]
	for id in DogBreeds.ORDER:
		var b := DogBreeds.breed(id)
		(
			out
			. append(
				{
					"id": id,
					"name": b["name"],
					"breed": b["breed"],
					"line": b["line"],
					"does": b.get("does", ""),
					"hint": hints.get(id, ""),
					"known":
					[
						saved == null or saved.may_walk(id, 0),
						saved == null or saved.may_walk(id, 1),
					],
				}
			)
		)
	return out


static func mount(sess: Session) -> void:
	var picker := DogPicker.new()
	sess.dog_picker = picker
	sess.add_child(picker)
	picker.set_dogs(cast())
	var stage := DogStage.new()
	picker.add_child(stage)
	picker.move_child(stage, 0)
	picker.looked.connect(func(id: String) -> void: stage.present(id, picker.knows(id)))
	picker.picked.connect(
		func(id: String, who: int) -> void:
			stage.prance()
			choose(sess, id, who)
	)
	picker.closed.connect(
		func() -> void:
			stage.hide_stage()
			var back: String = picker.get_meta("back", "")
			if back == "title" and sess.title_screen != null:
				sess.title_screen.open()
			elif back == "pause":
				sess.pause_menu.open(sess._can_restart())
	)
	picker.set_meta("stage", stage)


## Opens the picker from the title, the pause menu or, with B, the walk.
static func open(sess: Session, from: String) -> void:
	var picker := sess.dog_picker
	if picker == null:
		return
	picker.set_meta("back", from)
	var stage: DogStage = picker.get_meta("stage")
	stage.show_stage()
	picker.set_dogs(cast(null if SessionUi.unlocked(sess) else sess.progress))
	picker.open(sess.view.breed_names)


## Makes dog `who` a `id`, now and in the save.
static func choose(sess: Session, id: String, who := 0) -> void:
	var breed := wear(sess, id, who)
	if sess.progress == null:
		return
	if who == 0:
		sess.progress.dog_breed = breed
	else:
		sess.progress.dog_breed_2 = breed
	if sess.save_path != "":
		sess.progress.save_to(sess.save_path)
