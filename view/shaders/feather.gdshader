shader_type spatial;
render_mode cull_disabled;
// One feather, drawn many times (GullPlumage). COLOR is its paint on top
// (sRGB) times the instance's own shade; underneath it is pale, as a gull's
// wing is. UV.x runs across it from the shaft (-1 to 1), UV.y along it (m).

uniform vec3 under = vec3(0.93, 0.93, 0.91);

void fragment() {
	vec3 coat = FRONT_FACING ? COLOR.rgb : mix(under, COLOR.rgb, 0.22);
	float barb = sin((UV.y - abs(UV.x) * 0.03) * 520.0);
	float fine = clamp(1.0 - fwidth(UV.y) * 130.0, 0.0, 1.0);
	coat *= 1.0 + 0.045 * barb * fine;
	coat *= mix(0.8, 1.0, smoothstep(0.0, 0.09, abs(UV.x)));
	coat *= mix(1.0, 0.86, smoothstep(0.7, 1.0, abs(UV.x)));
	if (!OUTPUT_IS_SRGB) {
		coat = pow(max(coat, vec3(0.0)), vec3(2.2));
	}
	ALBEDO = coat;
	ROUGHNESS = 0.68;
	SPECULAR = 0.35;
}
