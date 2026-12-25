class_name Replay
extends RefCounted
## A recorded session: the seed, the layout, and every player's InputFrame
## for every tick. Because the sim is deterministic, this is the whole
## session. Checkpoint hashes every CHECKPOINT_TICKS locate the first tick a
## playback drifts. A replay file is how bugs are reported and how they
## become tests (ARCHITECTURE.md rule 2). File IO lives in app/ReplayFiles.

const MAGIC := "PLR2"
## 2 adds the mission's path after the frames, 3 the leash kind after it,
## 4 every change of dog, 5 the boss's part it starts at; older files still
## read (as standard leashes, as Millie, and from part one).
const VERSION := 5
const CHECKPOINT_TICKS := 600

var world_seed := 0
var players := 1
var layout_id := ""
## The mission's path (docs/specs/missions.md), empty for a free walk.
var mission_id := ""
## The part of a boss fight it starts at (SimWorld.start_mission).
var part := 1
## The leash kind (LeashKind) every pair walked with.
var leash := LeashKind.STANDARD
## Each change of dog, oldest first: {"tick", "pair", "kind"}, made before
## that tick's step (SimWorld.set_dog). The view reads the breed from it too.
var dogs: Array[Dictionary] = []
var game_version := ""
var frames := PackedByteArray()
## tick -> state hash, taken after that tick's step.
var checkpoints: Dictionary[int, String] = {}


func tick_count() -> int:
	@warning_ignore("integer_division")
	return frames.size() / (players * InputFrame.BYTES)


func record(inputs: Array[InputFrame]) -> void:
	for f in inputs:
		frames.append_array(f.to_bytes())


func record_dog(tick: int, pair: int, kind: String) -> void:
	dogs.append({"tick": tick, "pair": pair, "kind": kind})


## The changes of dog made before `tick`'s step.
func dogs_at(tick: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d in dogs:
		if d["tick"] == tick:
			out.append(d)
	return out


## Makes the changes due before the world's next step; returns them.
func change_dogs(world: SimWorld) -> Array[Dictionary]:
	var due := dogs_at(world.tick)
	for d in due:
		var pair: int = d["pair"]
		var kind: String = d["kind"]
		world.set_dog(pair, kind)
	return due


## Called after each recorded step with the world just stepped.
func maybe_checkpoint(world: SimWorld) -> void:
	if world.tick % CHECKPOINT_TICKS == 0:
		checkpoints[world.tick] = world.state_hash()


func inputs_at(tick: int) -> Array[InputFrame]:
	var out: Array[InputFrame] = []
	var base := tick * players * InputFrame.BYTES
	for p in players:
		out.append(InputFrame.from_bytes(frames, base + p * InputFrame.BYTES))
	return out


## The first `ticks` ticks, with the checkpoints inside them: a replay of
## the session so far. A replay always starts at tick 0, since the world it
## starts from is made from the seed and layout alone.
func cut(ticks: int) -> Replay:
	var r := Replay.new()
	r.world_seed = world_seed
	r.players = players
	r.layout_id = layout_id
	r.mission_id = mission_id
	r.leash = leash
	r.part = part
	r.game_version = game_version
	var keep := clampi(ticks, 0, tick_count())
	r.frames = frames.slice(0, keep * players * InputFrame.BYTES)
	for d in dogs:
		if d["tick"] <= keep:
			r.dogs.append(d)
	for t: int in checkpoints:
		if t <= keep:
			r.checkpoints[t] = checkpoints[t]
	return r


## Plays the whole replay into a fresh world. Returns the first tick whose
## checkpoint disagrees, or -1 when every checkpoint matches.
func verify(world: SimWorld) -> int:
	for t in tick_count():
		change_dogs(world)
		world.step(inputs_at(t))
		var expected: String = checkpoints.get(world.tick, "")
		if expected != "" and expected != world.state_hash():
			return world.tick
	return -1


func to_bytes() -> PackedByteArray:
	var buf := StreamPeerBuffer.new()
	buf.put_data(MAGIC.to_ascii_buffer())
	buf.put_u16(VERSION)
	buf.put_64(world_seed)
	buf.put_u8(players)
	buf.put_utf8_string(layout_id)
	buf.put_utf8_string(game_version)
	buf.put_u32(checkpoints.size())
	for t in checkpoints:
		buf.put_u32(t)
		buf.put_utf8_string(checkpoints[t])
	buf.put_u32(frames.size())
	buf.put_data(frames)
	buf.put_utf8_string(mission_id)
	buf.put_utf8_string(leash)
	buf.put_u16(dogs.size())
	for d in dogs:
		var at: int = d["tick"]
		var pair: int = d["pair"]
		var kind: String = d["kind"]
		buf.put_u32(at)
		buf.put_u8(pair)
		buf.put_utf8_string(kind)
	buf.put_u8(part)
	return buf.data_array


## Returns null for anything that is not a replay of a known version.
static func from_bytes(data: PackedByteArray) -> Replay:
	if data.size() < 6 or data.slice(0, 4).get_string_from_ascii() != MAGIC:
		return null
	var buf := StreamPeerBuffer.new()
	buf.data_array = data
	buf.seek(4)
	var version := buf.get_u16()
	if version < 1 or version > VERSION:
		return null
	var r := Replay.new()
	r.world_seed = buf.get_64()
	r.players = buf.get_u8()
	r.layout_id = buf.get_utf8_string()
	r.game_version = buf.get_utf8_string()
	for i in buf.get_u32():
		var t := buf.get_u32()
		r.checkpoints[t] = buf.get_utf8_string()
	var n := buf.get_u32()
	var got: Array = buf.get_data(n)
	if got[0] != OK:
		return null
	r.frames = got[1]
	if version >= 2:
		r.mission_id = buf.get_utf8_string()
	if version >= 3:
		r.leash = buf.get_utf8_string()
	if version >= 4:
		for i in buf.get_u16():
			var at := buf.get_u32()
			var pair := buf.get_u8()
			r.record_dog(at, pair, buf.get_utf8_string())
	if version >= 5:
		r.part = buf.get_u8()
	return r
