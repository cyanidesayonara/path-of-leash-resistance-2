# Rope step micro-benchmark (2026-12-06): 50 points, 12 iterations, verlet
# with gravity, against 16 vertical capsules and 8 boxes, brute force.
# Measured 1.24 ms/step brute force; with 2 capsules and 1 box (a broadphase
# leaving ~3 shapes) 0.25 ms/step. Run:
#   godot --headless -s tools/bench/rope_step_bench.gd
# Edit the shape counts (the two `for k in` loops and the inner loop) to vary.
extends SceneTree
const N := 50
const ITER := 12


func _init() -> void:
	var pts := PackedVector3Array()
	var prev := PackedVector3Array()
	for i in N:
		pts.append(Vector3(i * 0.1, 0.5, 0))
		prev.append(Vector3(i * 0.1, 0.5, 0))
	# 16 nearby capsules (a,b,r) + 8 boxes as AABB
	var ca := PackedVector3Array()
	var cb := PackedVector3Array()
	var cr := PackedFloat32Array()
	for k in 16:
		ca.append(Vector3(k * 0.3, 0, 0.05))
		cb.append(Vector3(k * 0.3, 1.2, 0.05))
		cr.append(0.04)
	var boxes: Array[AABB] = []
	for k in 8:
		boxes.append(AABB(Vector3(k * 0.6, 0, 0.3), Vector3(0.5, 0.45, 0.4)))
	var seg := 0.1
	var g := Vector3(0, -9.8, 0) * (1.0 / 120.0) * (1.0 / 120.0)
	var steps := 1200
	var t0 := Time.get_ticks_usec()
	for s in steps:
		for i in range(1, N - 1):
			var p := pts[i]
			var v := (p - prev[i]) * 0.98
			prev[i] = p
			pts[i] = p + v + g
		for it in ITER:
			for i in N - 1:
				var a := pts[i]
				var b := pts[i + 1]
				var d := b - a
				var l := d.length()
				if l < 1e-6:
					continue
				var c := d * ((l - seg) / l * 0.5)
				if i > 0:
					pts[i] = a + c
				if i + 1 < N - 1:
					pts[i + 1] = b - c
			for i in range(1, N - 1):
				var p := pts[i]
				if p.y < 0.0:
					p.y = 0.0
				for k in 16:
					var q := Geometry3D.get_closest_point_to_segment(p, ca[k], cb[k])
					var dd := p - q
					var r := cr[k] + 0.01
					if dd.length_squared() < r * r and dd.length_squared() > 1e-12:
						p = q + dd.normalized() * r
				for bx in boxes:
					if bx.has_point(p):
						p.y = bx.end.y
				pts[i] = p
	var dt := (Time.get_ticks_usec() - t0) / 1000.0
	var per := dt / steps
	print("N=%d ITER=%d steps=%d total=%.1f ms" % [N, ITER, steps, dt])
	print("per-step=%.3f ms, per-second-at-120Hz=%.1f ms" % [per, per * 120])
	quit()
