shader_type spatial;
// The paint of each thing of a MultiMesh in its own color (RiderView): the sculpt's
// hollows are in the vertex color, the color in the instance's custom data, both sRGB.

varying flat vec3 v_paint;

vec3 linear(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

void vertex() {
	v_paint = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	vec3 c = COLOR.rgb * v_paint;
	ALBEDO = OUTPUT_IS_SRGB ? c : linear(c);
	ROUGHNESS = 0.35;
	RIM = 0.2;
	RIM_TINT = 0.7;
}
