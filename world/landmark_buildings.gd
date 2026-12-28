class_name LandmarkBuildings
extends RefCounted
## Buildings sculpted for what they are, by their parcel's id, where a style's
## `houses` would draw a row of homes or a plain church
## (docs/specs/barri-style.md, Houses).


## The whole building in its node's frame; null for one drawn as houses.
static func mesh_for(s: Solid, cache: Dictionary[String, Material]) -> Mesh:
	if Basilica.is_part(s.id):
		return Basilica.mesh(s, cache)
	if GuellLodges.is_lodge(s.id):
		return GuellLodges.mesh(s, cache)
	if PowerStation.is_part(s.id):
		return PowerStation.mesh(s, cache)
	if PasseigHouses.is_house(s.id):
		return PasseigHouses.mesh(s, cache)
	if SitgesTown.is_part(s.id):
		return SitgesTown.mesh(s, cache)
	if TarracoTown.is_part(s.id):
		return TarracoTown.mesh(s, cache)
	if GoticTown.is_part(s.id):
		return GoticTown.mesh(s, cache)
	if RamblaTown.is_part(s.id):
		return RamblaTown.mesh(s, cache)
	if PortTown.is_part(s.id):
		return PortTown.mesh(s, cache)
	if RavalTown.is_part(s.id):
		return RavalTown.mesh(s, cache)
	if PoblenouTown.is_part(s.id):
		return PoblenouTown.mesh(s, cache)
	if SeafrontTown.is_part(s.id):
		return SeafrontTown.mesh(s, cache)
	if BadalonaTown.is_part(s.id):
		return BadalonaTown.mesh(s, cache)
	if s.id == StationHouse.HOUSE:
		return StationHouse.mesh(s, cache)
	if s.id == PoolClub.HOUSE:
		return PoolClub.house(s, cache)
	return null


## The height up to which its walls fill its parcel, so nothing is taken for
## hidden behind a roof that is not there.
static func hides_to(s: Solid) -> float:
	var share := 1.0
	if Basilica.is_part(s.id):
		share = Basilica.WALL_TOP
	elif GuellLodges.is_lodge(s.id):
		share = GuellLodges.WALLS
	elif s.id == StationHouse.HOUSE:
		share = StationHouse.WALLS
	elif PasseigHouses.is_house(s.id):
		share = PasseigHouses.WALLS
	elif SitgesTown.is_part(s.id):
		share = SitgesTown.WALLS
	elif TarracoTown.is_part(s.id):
		share = TarracoTown.WALLS
	elif GoticTown.is_part(s.id):
		share = GoticTown.WALLS
	elif RamblaTown.is_part(s.id):
		share = RamblaTown.WALLS
	elif PortTown.is_part(s.id):
		share = PortTown.WALLS
	elif RavalTown.is_part(s.id):
		share = RavalTown.WALLS
	elif PoblenouTown.is_part(s.id):
		share = PoblenouTown.WALLS
	elif SeafrontTown.is_part(s.id):
		share = SeafrontTown.WALLS
	elif BadalonaTown.is_part(s.id):
		share = BadalonaTown.WALLS
	elif s.id == PoolClub.HOUSE:
		share = PoolClub.WALLS
	return s.bottom() + s.half.y * 2.0 * share
