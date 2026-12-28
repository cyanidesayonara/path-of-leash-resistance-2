class_name Sights
extends RefCounted
## What is worth turning to look at just now (docs/specs/look-at.md): a show in
## the sky, a train going by, a landmark one is walking under. Each is an
## `id`, the `words` the prompt says and where it is `at`. Reads the sim.

const NEAR := 16.0  # m from the pair to a landmark's nearest wall
const TRAIN_NEAR := 34.0  # m
const CASTELL_NEAR := 20.0
const UP := 0.72  # of a landmark's height, where one looks
## The landmarks, by the solid each is.
const LANDMARKS: Dictionary[String, String] = {
	"virreina_church": "Look at the church",
	"gotic_cathedral": "Look at the cathedral",
	"pont_bisbe/0": "Look at the bridge",
	"gotic_pi_church": "Look at the church",
	"gotic_torre_1": "Look at the Roman towers",
	"basilica_temple": "Look at the Sagrada Família",
	"estel_ferit": "Look at the leaning cubes",
	"peix_daurat": "Look at the golden fish",
	"barc_torre_mar": "Look at the cable car tower",
	"magica_jets": "Look at the fountain",
	"sitges_church_w": "Look at the church",
	"pob_torre": "Look at the glass tower",
	"pob_xemeneia": "Look at the mill's chimney",
	"works_silo_1": "Look at the three chimneys",
	"rav_hotel": "Look at the round hotel",
	"pg_batllo_e": "Look at the roof like a dragon",
	"pg_pedrera_w": "Look at La Pedrera",
	"clock_tower": "Look at the clock tower",
	"bad_works": "Look at the old factory",
	"bad_hotel": "Look at the hotel",
	"bad_piscina": "Look at the pools",
	"far_port": "Look at the lighthouse",
	"mono": "Look at the monkey",
	"bad_town_hall": "Look at the town hall",
	"bad_mercat": "Look at the market",
	"tar_admiral": "Look at the admiral",
	"tarraco_tower": "Look at the Roman tower",
}

var _still: Array[Dictionary] = []


## The landmarks of `layout`.
func bind(layout: Layout) -> void:
	_still.clear()
	for s in layout.solids:
		if LANDMARKS.has(s.id):
			var at := Vector3(s.center.x, lerpf(s.bottom(), s.top(), UP), s.center.z)
			_still.append({"id": s.id, "words": LANDMARKS[s.id], "at": at, "solid": s})


## What there is to look at from `p`: something that is happening, or the
## nearest landmark not yet `seen`. {} for nothing.
func offer(world: SimWorld, p: Vector3, seen: Dictionary[String, bool]) -> Dictionary:
	var now := happening(world, p)
	if not now.is_empty():
		return now
	var best := {}
	var near := NEAR
	for one in _still:
		var id: String = one["id"]
		var gap := far_from(one, p)
		if gap < near and not seen.has(id):
			near = gap
			best = one
	return best


## m from `p` to the landmark `what`.
static func far_from(what: Dictionary, p: Vector3) -> float:
	var s: Solid = what["solid"]
	return Collide.gap(s, Vector3(p.x, s.center.y, p.z))


## Whether `what` stays where it is, as a landmark does.
func stands(what: Dictionary) -> bool:
	return what in _still


## A thing that is over in a moment, or {}.
func happening(world: SimWorld, p: Vector3) -> Dictionary:
	if world.cremada != null and world.cremada.sky().is_finite():
		if world.cremada.fire == CremadaSim.Fire.SHOW:
			return {"id": "drones", "words": "Look at the drones", "at": world.cremada.sky()}
		var top := world.cremada.dimoni + Vector3.UP * 4.0
		return {"id": "dimoni", "words": "Look at the demon", "at": top}
	if world.train != null and world.train.here(world.tick):
		var at := world.train.point(world.train.car(1, world.tick))
		if at.distance_to(p) < TRAIN_NEAR:
			return {"id": "train", "words": "Look at the train", "at": at + Vector3.UP * 1.5}
	var tower := world.castellers
	if tower != null and tower.phase != CastellersSim.Phase.PINYA:
		if tower.origin.distance_to(p) < CASTELL_NEAR:
			var up := tower.origin + Vector3.UP * 4.5
			return {"id": "castell", "words": "Look at the human tower", "at": up}
	return {}
