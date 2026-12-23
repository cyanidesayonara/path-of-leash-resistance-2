class_name SessionLlista
extends RefCounted
## The barri's Llista in live play (docs/specs/llista.md): watches the walk
## after each sim step, saves the items met, toasts each one and feeds the
## paper list. Out of the state hash; never runs under a drive or a replay.

var llista: Llista
var watch: LlistaWatch
var panel: LlistaPanel
var toast: LlistaToast
var _progress: SaveProgress
var _save_path := ""
var _scents: Scents
var _sess: Session
var _played := false


## The run for this session's layout, or null when the layout has no list.
static func start(sess: Session, layout_path: String) -> SessionLlista:
	if sess.progress == null:
		return null
	var r := DataReader.new()
	var found := LlistaFiles.for_layout(layout_path, sess.layout, r)
	if found == null or not r.errors.is_empty():
		if not r.errors.is_empty():
			printerr("llista: ", r.errors[0])
		return null
	var run := SessionLlista.new()
	run.llista = found
	run._sess = sess
	run._progress = sess.progress
	run._save_path = sess.save_path
	run.watch = LlistaWatch.new(found, sess.world, sess.progress.llista_met(found.id))
	run._scents = sess.view.scents
	run._scents.watch = run.watch
	run.panel = LlistaPanel.new()
	run.toast = LlistaToast.new()
	sess.add_child(run.panel)
	sess.add_child(run.toast)
	run.panel.set_list(found.title, run.items())
	run.panel.set_counts_for_stamp(SessionUi.network().items.has(found.station))
	return run


## After a sim step: newly met items are saved, toasted and ticked. Only a
## walk somebody plays: not the title's, and not before the first move.
func step(world: SimWorld, inputs: Array[InputFrame]) -> void:
	if _sess.title_screen != null and _sess.title_screen.visible:
		return
	for input in inputs:
		_played = _played or input.move != Vector2.ZERO or input.buttons != 0
	if not _played:
		return
	var fresh := watch.step(world)
	if fresh.is_empty():
		return
	if _progress.record_llista(llista.id, fresh) and _save_path != "":
		_progress.save_to(_save_path)
	for id in fresh:
		var i := llista.ids().find(id)
		toast.show_item(llista.label(i), watch.met_count(), llista.size(), llista.is_hidden(i))
	panel.set_list(llista.title, items())


## A drive's staged list: these items met, the rest not, nothing saved.
func stage(world: SimWorld, met: Array[String]) -> void:
	watch = LlistaWatch.new(llista, world, met)
	_scents.watch = watch
	panel.set_list(llista.title, items())


## The rows the panel shows, in the list's order.
func items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in llista.size():
		var row := {"label": llista.label(i), "met": watch.is_met(i), "core": llista.is_core(i)}
		row["hidden"] = llista.is_hidden(i)
		row["hint"] = llista.hints[i]
		out.append(row)
	return out
