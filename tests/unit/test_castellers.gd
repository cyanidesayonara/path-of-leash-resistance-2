extends TestCase
## Castellers human tower set piece (PoLR 1 catalogue #3, backlog 35).


func test_castellers_climbs_crowns_awards_equilibri_and_wobbles() -> void:
	var c := CastellersSim.new(Vector3(182.0, 0.15, 160.0))
	var d := DogSim.new()
	d.position = Vector3(185.0, 0.15, 160.0)
	var dogs: Array[DogSim] = [d]
	# Advance past PINYA + CLIMB into CROWN
	var ticks := roundi((CastellersSim.PINYA_TIME + CastellersSim.CLIMB_TIME + 0.5) * SimClock.HZ)
	for _t in ticks:
		c.step(dogs, SimClock.DT)
	check_eq(c.phase, CastellersSim.Phase.CROWN, "reaches CROWN phase")
	check_near(c.progress, 1.0, 1e-3, "tower at full height")
	# Plant paws near the tower during CROWN -> Equilibri!
	d.planted = true
	c.step(dogs, SimClock.DT)
	check_eq(c.equilibri, 1, "planting paws during CROWN earns Equilibri")
	# Charge the pinya fast -> wobble!
	d.planted = false
	d.position = c.origin + Vector3(1.0, 0.0, 0.0)
	d.velocity = Vector3(-4.0, 0.0, 0.0)
	c.step(dogs, SimClock.DT)
	check_eq(c.wobbles, 1, "fast charge into pinya wobbles tower")
	check(c.wobble > 0.5, "wobble amplitude spikes")


func test_castellers_spawns_only_on_gracia_loop() -> void:
	var sol := LayoutFiles.load_layout("res://data/layouts/placa_del_sol.json", DataReader.new())
	var w_sol := SimWorld.new(1, 1, sol)
	check(w_sol.castellers == null, "placa_del_sol keeps castellers null (goldens unchanged)")
	var gr := LayoutFiles.load_layout("res://data/layouts/gracia_loop.json", DataReader.new())
	var w_gr := SimWorld.new(1, 1, gr)
	check(w_gr.castellers != null, "gracia_loop spawns Castellers in Plaça del Diamant")
	var h0 := w_gr.state_hash()
	w_gr.step([InputFrame.make(Vector2.ZERO)])
	check(w_gr.state_hash() != h0, "castellers state is hashed")
