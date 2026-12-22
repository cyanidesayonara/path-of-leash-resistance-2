class_name SessionDogs
extends RefCounted
## Which dogs a Session walks: the save's, or the options', and the picker
## that changes them (docs/specs/dog-picker.md). Looks only, so a change
## lands in the walk it was made over.


## Puts the dogs on: --dog and --dog2 first, then the save's.
static func dress(sess: Session, opts: Dictionary[String, String]) -> void:
	var saved := sess.progress if sess.progress != null else SaveProgress.new()
	sess.view.set_breed(opts["dog"] if opts.has("dog") else saved.dog_breed)
	if sess.world.dogs.size() > 1:
		sess.view.set_breed(opts["dog2"] if opts.has("dog2") else saved.dog_breed_2, 1)


## The nine, as the picker shows them.
static func cast() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in DogBreeds.ORDER:
		var b := DogBreeds.breed(id)
		out.append({"id": id, "name": b["name"], "breed": b["breed"], "line": b["line"]})
	return out


static func mount(sess: Session) -> void:
	var picker := DogPicker.new()
	sess.dog_picker = picker
	sess.add_child(picker)
	picker.set_dogs(cast())
	var stage := DogStage.new()
	picker.add_child(stage)
	picker.move_child(stage, 0)
	picker.looked.connect(stage.present)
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
	picker.open(sess.view.breed_names)


## Makes dog `who` a `id`, now and in the save.
static func choose(sess: Session, id: String, who := 0) -> void:
	var breed := sess.view.set_breed(id, who)
	if sess.progress == null:
		return
	if who == 0:
		sess.progress.dog_breed = breed
	else:
		sess.progress.dog_breed_2 = breed
	if sess.save_path != "":
		sess.progress.save_to(sess.save_path)
