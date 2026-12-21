class_name LlistaWatch
extends RefCounted
## Watches a walk for a barri's Llista items (docs/specs/llista.md). Steps
## after the world, reads it and never writes it, so it stays out of the
## state hash and a replay plays the same with or without it. Items met in
## an earlier walk start met.

var llista: Llista
var _sim: MissionSim


func _init(p_llista: Llista, world: SimWorld, already: Array[String] = []) -> void:
	llista = p_llista
	_sim = MissionSim.new(llista.mission, world)
	_sim.watch_only = true
	for i in llista.size():
		if already.has(llista.item_id(i)):
			_sim.done[i] = 1


## The ids of the items met this step, in the list's order.
func step(world: SimWorld) -> Array[String]:
	var was := _sim.done.duplicate()
	_sim.step(world)
	var out: Array[String] = []
	for i in llista.size():
		if _sim.done[i] == 1 and was[i] == 0:
			out.append(llista.item_id(i))
	return out


func is_met(i: int) -> bool:
	return _sim.done[i] == 1


func met_count() -> int:
	return _sim.done.count(1)


func met_ids() -> Array[String]:
	var out: Array[String] = []
	for i in llista.size():
		if is_met(i):
			out.append(llista.item_id(i))
	return out
