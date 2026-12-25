class_name LeashSound
extends Node3D
## A dull thump when a leash that was slack snaps taut (docs/specs/pigeons.md,
## The first sounds), from where it went taut: the dog's end. Kept to real
## snaps so it never nags. Reads the sim and never writes it.

const SLACK := 0.98  # stretch under this is slack
const TAUT := 1.02  # stretch over this is taut
const SLACK_TIME := 0.4  # s slack before a snap counts
const DB := -8.0
const SOUND_RANGE := 30.0  # m

var _world: SimWorld
var _players: Array[AudioStreamPlayer3D] = []
var _slack_for := PackedFloat64Array()


func bind(world: SimWorld) -> void:
	_world = world
	var stream := SoundSynth.taut()
	for _i in world.ropes.size():
		var p := AudioStreamPlayer3D.new()
		p.stream = stream
		p.volume_db = DB
		p.bus = AudioBuses.EFFECTS
		p.max_distance = SOUND_RANGE
		add_child(p)
		_players.append(p)
		_slack_for.append(0.0)


## Call once a frame.
func update(dt: float) -> void:
	if _world == null:
		return
	for i in _world.ropes.size():
		var stretch := _world.ropes[i].stretch
		if stretch < SLACK:
			_slack_for[i] += dt
		elif stretch > TAUT:
			if _slack_for[i] >= SLACK_TIME:
				_players[i].position = _world.dogs[i].collar()
				_players[i].pitch_scale = 1.0 + 0.1 * i
				_players[i].play()
			_slack_for[i] = 0.0
