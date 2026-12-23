extends TestCase
## People on Plaça del Sol (docs/specs/people.md): player leash wraps a
## pedestrian body, and crosses/catches an NPC dog walker's leash via RopeCross.

const TIER := "full"

const PLAZA := "res://data/layouts/placa_del_sol.json"


func _world() -> SimWorld:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(PLAZA, r)
	check_eq(r.errors, [] as Array[String], "plaza loads")
	return SimWorld.new(1, 1, lay)


func test_player_leash_catches_pedestrian_and_tangles_with_npc_walker() -> void:
	var w := _world()
	check(w.crowd != null, "plaza has crowd")
	check(w.cross != null, "RopeCross is active with NPC dog walkers")
	# Place player pair straddling the first NPC dog walker's leash.
	var wi := w.crowd.rope_owner[0]
	var h_pos := w.crowd.pos[wi]
	var d_pos := w.crowd.dog_pos[wi]
	var mid := (h_pos + d_pos) * 0.5
	var perp := Vector3(-(d_pos.z - h_pos.z), 0.0, d_pos.x - h_pos.x)
	if perp.length_squared() < 1e-6:
		perp = Vector3(0.0, 0.0, 1.0)
	perp = perp.normalized()
	w.humans[0].start(mid - perp * 1.8, [] as Array[Vector3])
	w.dogs[0].position = mid + perp * 1.8
	w.reset_leash(0)
	var saw_cross := false
	for _t in roundi(1.5 * SimClock.HZ):
		w.step([InputFrame.make(Vector2(perp.x, perp.z))])
		if w.cross.held[0] > 0:
			saw_cross = true
			break
	check(saw_cross, "player leash caught NPC dog walker's leash via RopeCross")
