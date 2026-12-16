extends TestCase
## The chaos combo played for real (docs/specs/combos.md): laps round a
## lamppost wrap it, the pull arms a whirl, the human flies clear, and the
## chain banks wrap + whirl + fling times three once its window runs out.

const TIER := "full"  # run_tests.sh --fast skips this file

const STREET := "res://data/layouts/test_street.json"
const SIDEWALK_Y := 0.15
const LAP_RADIUS := 1.0


func test_wrap_whirl_fling_banks_the_chaos_combo() -> void:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	var lamp := lay.solid("lamp_s1")
	var c := Vector3(lamp.center.x, SIDEWALK_Y, lamp.center.z)
	w.humans[0].start(Vector3(c.x - 3.0, SIDEWALK_Y, c.z + 1.0), [] as Array[Vector3])
	w.dogs[0].position = c + Vector3(0.0, 0.0, LAP_RADIUS)
	w.ropes[0].reset(w.dogs[0].collar(), w.humans[0].hand())
	var combo := w.combos[0]
	var swept := 0.0
	var last := atan2(w.dogs[0].position.z - c.z, w.dogs[0].position.x - c.x)
	var saw_whirl := false
	var chain: Array[String] = []
	for _t in roundi(16.0 * SimClock.HZ):
		var move := Vector2(1.0, 0.0) if not saw_whirl or combo.multiplier < 3 else Vector2.ZERO
		if absf(swept) < TAU * 1.5 and not saw_whirl:
			var to := w.dogs[0].position - c
			var tangent := Vector2(-to.z, to.x).normalized()
			var radial := (
				Vector2(to.x, to.z).normalized() * (LAP_RADIUS - Vector2(to.x, to.z).length())
			)
			move = (tangent + radial * 2.0).limit_length(1.0)
		w.step([InputFrame.make(move)])
		var now := atan2(w.dogs[0].position.z - c.z, w.dogs[0].position.x - c.x)
		swept += wrapf(now - last, -PI, PI)
		last = now
		saw_whirl = saw_whirl or w.whirls[0].state == WhirlSim.State.WHIRLING
		if combo.multiplier > 0:
			chain.clear()
			for k in combo.tricks:
				chain.append(ComboSim.NAMES[k])
		if combo.banks > 0:
			break
	check_eq(chain, ["WRAP", "WHIRL", "FLING"] as Array[String], "the chain was the chaos combo")
	check_eq(combo.banks, 1, "it banked")
	check_eq(combo.score, 2250, "(100 + 250 + 400) x 3")
	check_eq(combo.losses, 0, "the fling landed with the phone whole")
