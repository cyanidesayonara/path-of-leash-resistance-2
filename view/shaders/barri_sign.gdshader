shader_type spatial;
// The letters of a barri's nameplate (docs/specs/skyline.md, The name): plain
// enamel, lit a little from within at night.
uniform vec3 enamel : source_color = vec3(0.98, 0.95, 0.88);
uniform float night = 0.0;

void fragment() {
	ALBEDO = enamel;
	ROUGHNESS = 0.45;
	EMISSION = enamel * night * 0.5;
}
