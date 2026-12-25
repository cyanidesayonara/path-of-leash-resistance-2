class_name SessionHumans
extends RefCounted
## What each player's human looks like in a Session: the save's, and the
## picker that changes it (docs/specs/your-human.md). Looks only, so a
## recording says nothing about it.


## Before the view builds anybody: live play wears the save's looks, and
## drives and replays the usual ones.
static func dress(sess: Session) -> void:
	for who in HumanLook.worn.size():
		var saved: Dictionary = {}
		if sess.progress != null:
			saved = sess.progress.human_looks[who]
		HumanLook.worn[who] = HumanLook.valid(saved, who)


static func mount(sess: Session) -> void:
	var picker := HumanPicker.new()
	sess.human_picker = picker
	sess.add_child(picker)
	picker.set_parts(HumanLook.PARTS)
	var stage := HumanStage.new()
	picker.add_child(stage)
	picker.move_child(stage, 0)
	picker.set_meta("stage", stage)
	picker.set_meta("face", true)
	picker.attended.connect(
		func(face: bool) -> void:
			picker.set_meta("face", face)
			stage.present(HumanLook.worn[picker.who], picker.who, face)
	)
	picker.changed.connect(
		func(look: Dictionary, who: int) -> void:
			var face: bool = picker.get_meta("face")
			choose(sess, look, who)
			stage.present(look, who, face)
	)
	picker.rolled.connect(
		func(who: int) -> void:
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			stage.please()
			picker.show_look(HumanLook.rolled(HumanLook.worn[who], rng))
	)
	picker.reset.connect(func(who: int) -> void: picker.show_look(HumanLook.usual(who)))
	picker.closed.connect(
		func() -> void:
			stage.hide_stage()
			_keep(sess)
			var back: String = picker.get_meta("back", "")
			if back == "title" and sess.title_screen != null:
				sess.title_screen.open()
			elif back == "pause":
				sess.pause_menu.open(sess._can_restart())
	)


## Opens the picker from the title or the pause menu.
static func open(sess: Session, from: String) -> void:
	var picker := sess.human_picker
	if picker == null:
		return
	picker.set_meta("back", from)
	var stage: HumanStage = picker.get_meta("stage")
	stage.show_stage()
	picker.open(HumanLook.worn.slice(0, sess.world.humans.size()))


## Dresses player `who`'s human, now and in the save.
static func choose(sess: Session, look: Dictionary, who: int) -> void:
	if HumanLook.worn[who] == look:
		return
	HumanLook.worn[who] = look.duplicate()
	sess.view.dress_human(who)
	if sess.progress != null:
		sess.progress.human_looks[who] = look.duplicate()


## Written once, when the screen closes: a look is many small changes.
static func _keep(sess: Session) -> void:
	if sess.progress != null and sess.save_path != "":
		sess.progress.save_to(sess.save_path)
