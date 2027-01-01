class_name BuriedFind
extends RefCounted
## Something lost, buried under one of a barri's patches of loose earth
## (docs/specs/buried-find.md, backlog 90). Which one is the walk's seed's to
## say. Any dog who digs there brings it up; holding Sniff near it, she can
## smell where it is (Scents). Steps after DogBusiness, whose digs these are.

const KIND := "loose_earth"
const SCENT := 14.0  # m a nose to the ground finds it from

## The patches, as spots of DogBusiness, and the one it is under.
var patches: Array[int] = []
var under := -1
## What it is: the patch's variant, one for the barri (LostThings).
var item := ""
var at := Vector3.ZERO
## The dog who dug it up, -1 while it lies there.
var found_by := -1

var _business: DogBusiness


func _init(business: DogBusiness, rng: SimRng) -> void:
	_business = business
	for k in business.spots.size():
		if business.spots[k].kind.id == KIND:
			patches.append(k)
	under = patches[rng.range_int(0, patches.size() - 1)]
	var s := business.spots[under]
	item = s.variant
	at = Vector3(s.center.x, s.bottom(), s.center.z)


static func has_in(solids: Array[Solid]) -> bool:
	for s in solids:
		if s.kind.id == KIND:
			return true
	return false


func step() -> void:
	if found_by >= 0:
		return
	for i in _business.done.size():
		if dug(i, under):
			found_by = i
			return


## Whether dog `i` has dug at spot `k`.
func dug(i: int, k: int) -> bool:
	return _business.done[i][k] & DogBusiness.Act.DIG != 0


## Whether a dog at `p` with her nose to the ground smells it.
func smelled_from(p: Vector3) -> bool:
	return found_by < 0 and Vector2(p.x - at.x, p.z - at.z).length() <= SCENT


func write_state(out: StreamPeerBuffer) -> void:
	out.put_32(under)
	out.put_32(found_by)
