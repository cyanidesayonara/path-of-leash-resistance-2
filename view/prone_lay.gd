class_name ProneLay
extends RefCounted
## Which way a fallen human lies (docs/specs/human-autopilot.md, rule 3):
## the body is drawn a whole height long on the ground, so it must find
## floor clear of walls, poles and benches. Santtu's PR 115 playtest: flung
## into a wall and laid out behind its facing, the human lay half inside it.
## The view picks the way when the fall starts and again whenever the body,
## dragged by the leash, comes too close to something; the sim never reads
## it, and this only reads the sim's solids.

## How close the body's center line may come to a solid: the torso's
## radius (0.28 m) and the arms beside it reach about 0.37 m.
const CLEAR := 0.4  # m
## Solids lower than this above the body's floor are stepped over, not lain
## into (a curb's lip); the body lies no higher than LIE_HEIGHT.
const LOW := 0.05  # m
const LIE_HEIGHT := 0.6  # m
## Ways tried, starting from the natural one (backward, as a fall goes).
const TRIES := 16
## Points along the body's length, under a thin pole's width apart, from
## the center of the foot's rounded end (FEET along: the end itself is no
## wider than a point) to the top of the head.
const SAMPLES := 12
const FEET := 0.28  # m


## The way to lie from `at`: the first of TRIES ways round from `natural`,
## alternating sides, whose whole length clears every solid that blocks
## bodies by CLEAR; with none clear, the most open one (closer than CLEAR).
static func direction(grid: SolidGrid, at: Vector3, natural: Vector3) -> Vector3:
	var flat := Vector3(natural.x, 0.0, natural.z)
	if flat.length_squared() < 1e-6:
		flat = Vector3.BACK
	flat = flat.normalized()
	var best := flat
	var best_gap := -INF
	for n in TRIES:
		@warning_ignore("integer_division")
		var step := (n + 1) / 2
		var side := 1.0 if n % 2 == 1 else -1.0
		var dir := flat.rotated(Vector3.UP, side * TAU * float(step) / float(TRIES))
		var gap := clearance(grid, at, dir)
		if gap >= CLEAR:
			return dir
		if gap > best_gap:
			best_gap = gap
			best = dir
	return best


## The smallest gap between the body laid from `at` along `dir` and any
## solid that blocks bodies between LOW and LIE_HEIGHT above `at`. Reads
## the grid's footprints only: SolidGrid.near would write its query marks.
static func clearance(grid: SolidGrid, at: Vector3, dir: Vector3) -> float:
	var tip := at + dir * HumanSim.HEIGHT
	var lo := Vector2(minf(at.x, tip.x) - CLEAR, minf(at.z, tip.z) - CLEAR)
	var hi := Vector2(maxf(at.x, tip.x) + CLEAR, maxf(at.z, tip.z) + CLEAR)
	var worst := INF
	for i in grid.solids.size():
		if grid.blocker[i] == 0 or not blocks_lying(grid.top[i], grid.bottom[i], at.y):
			continue
		if grid.hi[i].x < lo.x or grid.lo[i].x > hi.x or grid.hi[i].y < lo.y or grid.lo[i].y > hi.y:
			continue
		for k in SAMPLES:
			var p := at + dir * along(k, SAMPLES)
			worst = minf(worst, Collide.gap(grid.solids[i], p))
	return worst


## How far along the body the `k`th of `count` points lies (m).
static func along(k: int, count: int) -> float:
	return FEET + (HumanSim.HEIGHT - FEET) * float(k) / float(count - 1)


## Whether a solid from `bottom` to `top` stands in the way of a body lying
## on the floor at `floor_y`.
static func blocks_lying(top: float, bottom: float, floor_y: float) -> bool:
	return top > floor_y + LOW and bottom < floor_y + LIE_HEIGHT


## The way to keep lying at `at`: `cached` while it stays clear, else a new
## way chosen from it (or from `facing`, the way they fell, if none yet).
static func keep(grid: SolidGrid, at: Vector3, cached: Vector3, facing: Vector3) -> Vector3:
	if cached != Vector3.ZERO and clearance(grid, at, cached) >= CLEAR:
		return cached
	return direction(grid, at, cached if cached != Vector3.ZERO else facing)


## The body's basis lying along `dir`, face up: its up axis along the
## ground, its front to the sky.
static func basis(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var z := Vector3.DOWN
	return Basis(y.cross(z), y, z)
