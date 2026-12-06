class_name SimRng
extends RefCounted
## A seeded generator per system (ARCHITECTURE.md rule 2): the rope, the
## crowd and the weather each draw from their own stream, so adding a draw in
## one system never changes another's numbers. Seeds mix the world seed with
## the system's name by FNV-1a 64, which is the same on every platform.

const FNV_BASIS := -3750763034362895579
const FNV_PRIME := 1099511628211

var _rng := RandomNumberGenerator.new()


static func fnv1a(text: String, basis: int = FNV_BASIS) -> int:
	var h := basis
	for b in text.to_utf8_buffer():
		h = (h ^ b) * FNV_PRIME
	return h


static func for_system(world_seed: int, system: String) -> SimRng:
	var r := SimRng.new()
	r._rng.seed = fnv1a(system, fnv1a(str(world_seed)))
	return r


func next_float() -> float:
	return _rng.randf()


func range_float(lo: float, hi: float) -> float:
	return _rng.randf_range(lo, hi)


func range_int(lo: int, hi: int) -> int:
	return _rng.randi_range(lo, hi)


func get_state() -> int:
	return _rng.state


func set_state(s: int) -> void:
	_rng.state = s
