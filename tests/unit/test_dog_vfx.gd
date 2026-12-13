extends TestCase
## Tactile dog & impact VFX (DogVfx): sprint dust puffs, dig dirt bursts, and
## impact sparks emitted in a single pooled MultiMesh.


func test_dog_vfx_emits_and_decays_particles() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	var vfx := DogVfx.new()
	vfx.bind(w)
	check_eq(vfx.active_count, 0, "starts quiet")
	vfx.burst(Vector3.ZERO, 8, DogVfx.BONK_COLOR, 2.0, 2.0, 0.15, 0.4)
	vfx.update(0.05)
	check_eq(vfx.active_count, 8, "eight burst particles active")
	vfx.update(0.5)
	check_eq(vfx.active_count, 0, "particles expire cleanly")
	vfx.free()
