class_name Meeting
extends RefCounted
## Two dogs meet nose to nose (docs/specs/meeting-dogs.md): a dog who comes
## within REACH of the one waiting at `at` and stays there, nearly still,
## has met them. Reads the walk and never writes it, so it is out of the
## state hash and a replay plays the same with or without it.

const REACH := 1.8  # m between two dogs standing: a nose apart
const STILL := 1.2  # m/s, passing at a trot is not a meeting
const TIME := 0.7  # s
const LEVEL := 1.0  # m of height

var at := Vector3.ZERO
var done := false
var _held := 0.0


func _init(p_at: Vector3) -> void:
	at = p_at


## True on the step they have met.
func step(world: SimWorld, dt: float) -> bool:
	if done:
		return false
	var near := false
	for d in world.dogs:
		near = near or (_beside(d.position) and _pace(d) < STILL)
	_held = _held + dt if near else 0.0
	done = _held >= TIME
	return done


func _beside(p: Vector3) -> bool:
	return absf(p.y - at.y) < LEVEL and Vector2(p.x - at.x, p.z - at.z).length() < REACH


static func _pace(d: DogSim) -> float:
	return Vector2(d.velocity.x, d.velocity.z).length()
