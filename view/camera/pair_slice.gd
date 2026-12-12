class_name PairSlice
extends RefCounted
## One pair of a SimWorld seen as a world of its own, for a split-screen
## half's camera rig (docs/specs/camera.md, Co-op): the same dog, human,
## rope, tug and whirl objects and the same solids, nothing copied. The view
## only reads it; nothing steps it.

## A world of the view's own, never the sim's: only its arrays are filled.
var slice := SimWorld.new(0, 0)


## Points the slice at pair `i` of `source`, as it stands this frame.
func fill(source: SimWorld, i: int) -> SimWorld:
	slice.tick = source.tick
	slice.solids = source.solids
	slice.rope_obstacles = source.rope_obstacles
	slice.solid_grid = source.solid_grid
	slice.dogs.clear()
	slice.humans.clear()
	slice.ropes.clear()
	slice.tugs.clear()
	slice.whirls.clear()
	slice.dogs.append(source.dogs[i])
	if i < source.humans.size():
		slice.humans.append(source.humans[i])
		slice.ropes.append(source.ropes[i])
		slice.tugs.append(source.tugs[i])
		slice.whirls.append(source.whirls[i])
	return slice
