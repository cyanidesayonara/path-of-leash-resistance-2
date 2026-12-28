class_name FestaAudio
extends AudioStreamPlayer3D
## The band that goes with the giants (FestaSynth): heard from where they are,
## quicker while they spin, and the game's own music makes room for it.

const HEARD := 46.0  # m
const LOUD := -4.0  # dB
const SPIN := 1.12  # how much quicker
const EASE := 1.4  # 1/s
const HUSH := 0.85  # of the game's own music, beside them


## A band for `world`'s giants, or null when nobody dances.
static func open(world: SimWorld) -> FestaAudio:
	if world.gegant == null or not world.gegant.paired():
		return null
	var a := FestaAudio.new()
	a.name = "Grallers"
	a.stream = FestaSynth.grallers()
	a.bus = AudioBuses.EFFECTS
	a.volume_db = LOUD
	a.max_distance = HEARD
	a.unit_size = 9.0
	a.autoplay = true
	return a


## Goes along with them. Returns how much the other music should give way (0 to
## 1) to somebody at `ear`.
func follow(g: GegantSim, ear: Vector3, dt: float) -> float:
	position = (g.pos + g.partner) * 0.5 + Vector3.UP * 1.5
	var want := 1.0 if g.state == GegantSim.State.WALK else SPIN
	pitch_scale = move_toward(pitch_scale, want, EASE * dt * (SPIN - 1.0))
	return HUSH * (1.0 - smoothstep(HEARD * 0.35, HEARD, position.distance_to(ear)))
