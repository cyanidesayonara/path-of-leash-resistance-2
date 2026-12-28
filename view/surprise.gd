class_name Surprise
extends Node3D
## Something small that happens in the street once in a while (Surprises). Each
## kind starts near the dog, goes its own way and is over by itself. Drawing
## only: it reads the dogs and the walls, and the sim never knows.

## Called with a sound's name (StreetSynth) and where it is.
var heard := Callable()
var grid: SolidGrid
var rng: RandomNumberGenerator


## Whether it starts on a balcony, which `start` is then given.
func from_balcony() -> bool:
	return false


## Begins near `dog`, who goes `way`; false when there is no room for it here.
func start(_dog: Vector3, _way: Vector3, _balcony: Transform3D) -> bool:
	return false


## Goes on by `dt`; false when it is over.
func step(_dt: float, _dogs: Array[DogSim]) -> bool:
	return false


func tell(sound: String, at: Vector3) -> void:
	if heard.is_valid():
		heard.call(sound, at)


## `p` out of the walls, for a thing of `radius`.
func clear(p: Vector3, radius: float) -> Vector3:
	return Collide.push_out_near(grid, p, radius, radius)


func ground(p: Vector3, fallback: float) -> float:
	return Collide.floor_near(grid, p, fallback)
