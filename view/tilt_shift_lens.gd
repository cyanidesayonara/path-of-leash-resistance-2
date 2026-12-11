class_name TiltShiftLens
extends RefCounted
## The tilt-shift lens's numbers (docs/specs/tilt-shift.md): where the band
## in focus lies and how much a pixel blurs. Pure, so the rule that gameplay
## is never blurred is a test; view/shaders/tilt_shift.glsl computes the
## same weight per pixel from the values `frame` leaves here.
##
## The band is framed round the points that must stay sharp (each dog, each
## human, every leash point): it spans them all on screen, and no less than
## BAND_HALF, and depth softens only what lies nearer or farther than they
## do. So whatever the camera does, a sharp point weighs nothing.

enum Setting { OFF, SUBTLE, FULL }

## Half the band in focus, in NDC (2 is the screen's height): 30% of it.
const BAND_HALF := 0.3
## How far beyond the highest and lowest sharp point the band reaches (NDC).
const BAND_PAD := 0.06
## From the band's edge to full blur (NDC).
const FALLOFF := 0.7
## The sharp depth range grows by this share of itself each way.
const DEPTH_PAD := 0.1
## Nearer than the sharp range by this share of its near edge: full depth blur.
const DEPTH_FRONT := 0.5
## Farther than the sharp range by this share of its far edge: full depth blur.
const DEPTH_BACK := 1.5
## How much depth alone blurs, inside the band or out.
const IN_BAND_DEPTH := 0.4
## The widest blur at full strength, in pixels at 1080 lines.
const MAX_BLUR_PX := 8.0
const LINES := 1080.0
## SUBTLE's share of FULL.
const SUBTLE := 0.5
## The grade at full strength: saturation and contrast lifted by these.
const SATURATION := 0.2
const CONTRAST := 0.08

## Where the band's middle is (NDC, up positive).
var focus_y := 0.0
var band_half := BAND_HALF
## The sharp depth range (m along the view).
var near := 0.0
var far := INF
## 0 (no lens) to 1 (full): the setting times the view's share.
var strength := 0.0


static func parse(text: String) -> Setting:
	match text:
		"subtle":
			return Setting.SUBTLE
		"full":
			return Setting.FULL
	return Setting.OFF


static func setting_name(s: Setting) -> String:
	return ["off", "subtle", "full"][s]


static func next_setting(s: Setting) -> Setting:
	return ((s + 1) % Setting.size()) as Setting


static func setting_share(s: Setting) -> float:
	match s:
		Setting.SUBTLE:
			return SUBTLE
		Setting.FULL:
			return 1.0
	return 0.0


## Frames the band round `sharp` (each x: NDC y, y: depth in m; points
## behind the camera left out by the caller), for a view that gets `share`
## of the lens: none in play, all of it zoomed out (Overview.share,
## DECISIONS.md 23).
func frame(sharp: PackedVector2Array, setting: Setting, share: float) -> void:
	strength = setting_share(setting) * clampf(share, 0.0, 1.0)
	if sharp.is_empty():
		focus_y = 0.0
		band_half = BAND_HALF
		near = 0.0
		far = INF
		return
	var lo := INF
	var hi := -INF
	var z0 := INF
	var z1 := 0.0
	for p in sharp:
		lo = minf(lo, p.x)
		hi = maxf(hi, p.x)
		z0 = minf(z0, p.y)
		z1 = maxf(z1, p.y)
	focus_y = (lo + hi) * 0.5
	band_half = maxf(BAND_HALF, (hi - lo) * 0.5 + BAND_PAD)
	near = z0 * (1.0 - DEPTH_PAD)
	far = z1 * (1.0 + DEPTH_PAD)


## How blurred a pixel at NDC height `ndc_y` and depth `depth` (m) is, 0 to
## 1 of the widest blur. The shader's `weight` is this.
func weight(ndc_y: float, depth: float) -> float:
	var t := clampf((absf(ndc_y - focus_y) - band_half) / FALLOFF, 0.0, 1.0)
	var band := t * t * (3.0 - 2.0 * t)
	var dz := 0.0
	if depth < near:
		dz = clampf((near - depth) / (near * DEPTH_FRONT), 0.0, 1.0)
	elif depth > far:
		dz = clampf((depth - far) / (far * DEPTH_BACK), 0.0, 1.0)
	return maxf(band, IN_BAND_DEPTH * dz) * strength


## The widest blur in pixels for a picture `lines` tall.
static func max_blur_px(lines: float) -> float:
	return MAX_BLUR_PX * lines / LINES
