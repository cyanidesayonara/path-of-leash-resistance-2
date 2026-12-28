class_name LedgeAudit
extends RefCounted
## Ground higher than a body can step up needs something in the way
## (docs/specs/layout.md, Levels): ground blocks nobody, so without a wall a
## dog walks in under a terrace, or under a flight of stairs from its side,
## and walks off the top of it. Every edge of every piece of ground is tried
## from both sides.

const EVERY := 0.5  # m between the spots tried along an edge
const OUT := 0.32  # m from the edge a body stands, on either side
const NUDGE := 0.013  # m, so no spot lies exactly on a wall's face
const LEVELS := 8.0  # m, a drop past this is the edge of the map


static func problems(layout: Layout) -> Array[String]:
	var out: Array[String] = []
	var ground: Array[Solid] = []
	var dry: Array[Solid] = []  # nobody stands in the sea, or a river
	for s in layout.solids:
		if s.id.begins_with("sea_water"):
			continue
		dry.append(s)
		if s.kind.shape == KindRecord.Shape.GROUND:
			ground.append(s)
	var grid := SolidGrid.new(dry)
	for s in ground:
		if s.kind.id == "deck":
			# room to stand under it is what it is for, but the leash does not
			# ask how low a pole starts
			for p in dry:
				if p.kind.shape == KindRecord.Shape.POLE and _stands_on(p, s):
					out.append("%s: a pole on the deck %s catches a leash under it" % [p.id, s.id])
			continue
		for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var bad := _edge(s, way, grid)
			if bad != "":
				out.append(bad)
	return out


static func _stands_on(p: Solid, deck: Solid) -> bool:
	var out := Vector2(absf(p.center.x - deck.center.x), absf(p.center.z - deck.center.z))
	return p.bottom() > deck.bottom() and out.x <= deck.half.x and out.y <= deck.half.z


static func _edge(s: Solid, way: Vector2, grid: SolidGrid) -> String:
	var half := Vector2(s.half.x, s.half.z)
	var along := Vector2(way.y, way.x).abs()
	var long := half.dot(along) * 2.0
	var count := maxi(1, floori(long / EVERY))
	for k in count:
		var side := along * ((k + 0.5) / count * long - long * 0.5)
		var edge := Vector2(s.center.x, s.center.z) + way * (half + Vector2.ONE * NUDGE) + side
		var out := edge + way * OUT
		if _floor(grid, out, s.top() + Collide.STEP_UP) >= s.top():
			continue  # a step up, whatever lies under it
		var low := _floor(grid, out, s.top() + 0.01)
		if low == -INF or s.top() - low <= Collide.STEP_UP or s.top() - low > LEVELS:
			continue
		if _open(grid, edge, low) and _open(grid, out, low):
			return (
				"%s: nothing stops a body going in under it at (%.1f, %.1f)"
				% [s.id, edge.x, edge.y]
			)
		if _open(grid, edge, s.top()) and _open(grid, edge - way * OUT, s.top()):
			return (
				"%s: nothing stops a body falling off it at (%.1f, %.1f)" % [s.id, edge.x, edge.y]
			)
	return ""


static func _floor(grid: SolidGrid, at: Vector2, under: float) -> float:
	return Collide.floor_near(grid, Vector3(at.x, under - Collide.STEP_UP, at.y), -INF)


## Whether a dog fits at `at` with her feet at `y`.
static func _open(grid: SolidGrid, at: Vector2, y: float) -> bool:
	var p := Vector3(at.x, y, at.y)
	return Collide.push_out_near(grid, p, DogSim.RADIUS, DogSim.HEIGHT) == p
