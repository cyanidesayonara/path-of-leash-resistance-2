class_name Seasons
extends RefCounted
## What the time of year does to a barri (docs/specs/weather.md, Seasons): in
## autumn its plane trees turn, each its own shade, and the leaves lie in heaps;
## in winter they are bare. Palms, pines and holm oaks stay as they are. Summer
## is "", the year's usual.

const AUTUMN := "autumn"
const WINTER := "winter"
## Deeper than leaves are: noon bleaches them. A few trees hold out.
const TURNED: Array[Color] = [
	Color("#c97a1e"),
	Color("#b8561c"),
	Color("#cf8c1c"),
	Color("#a03c1c"),
	Color("#b98f2a"),
	Color("#8f4420"),
]
const HOLD_OUT := 0.16  # of the trees still in summer's green, a little faded
## How many times summer's leaves lie about: under a tree, and on the street.
const HEAPS: Dictionary[String, float] = {AUTUMN: 7.0, WINTER: 1.5}
const STREWN: Dictionary[String, float] = {AUTUMN: 5.0, WINTER: 1.6}
const LYING := Color("#a8501c")
const TWIGS := 4  # to each limb of a bare tree
const TWIG := Vector3(0.018, 0.05, 1.7)  # m, its tip, its foot and its length


static func heaps(season: String) -> float:
	return HEAPS[season] if HEAPS.has(season) else 1.0


static func strewn(season: String) -> float:
	return STREWN[season] if STREWN.has(season) else 1.0


## What color the leaves of the tree `id` are, `summer`'s in summer.
static func leaf(season: String, id: String, summer: Color) -> Color:
	if season != AUTUMN:
		return summer
	var h := absi(("leaf " + id).hash())
	if h % 100 < roundi(HOLD_OUT * 100.0):
		return summer.lerp(TURNED[0], 0.3)
	return TURNED[h % TURNED.size()]


static func is_bare(season: String) -> bool:
	return season == WINTER


## The color of what has fallen.
static func fallen(season: String, summer: Color) -> Color:
	return LYING if season == AUTUMN else summer


## The twigs of one bare limb, along its own y from its middle.
static func twigs(limb: Basis, at: Vector3, grow: float, turn: int, bark: Material) -> Array[Array]:
	var out: Array[Array] = []
	for k in TWIGS:
		var up := 0.25 + 0.3 * k
		var yaw := (turn + k * 137) % 360 * PI / 180.0
		var lean := limb * Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.55 + 0.1 * (k % 3))
		var c := CylinderMesh.new()
		c.top_radius = TWIG.x * grow
		c.bottom_radius = TWIG.y * grow
		c.height = TWIG.z * grow
		c.radial_segments = 5
		var middle := at + limb.y * up * grow + lean.y * TWIG.z * 0.5 * grow
		out.append(StreetFurniture._part(c, middle, bark, lean))
	return out
