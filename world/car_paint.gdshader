shader_type spatial;
// Every surface of a car (CarMesh): its own color, or that of the one car of a MultiMesh
// (CarView), which also says how far into the haze round the barri it has gone.

uniform vec3 color : source_color = vec3(1.0);
uniform bool own = false;  // painted in the instance's custom data, sRGB
uniform vec3 haze : source_color = vec3(0.87, 0.85, 0.81);
uniform float roughness = 0.4;
uniform float metallic = 0.0;
uniform float glow = 0.0;

varying flat vec3 v_paint;
varying flat float v_gone;

vec3 linear(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

void vertex() {
	v_paint = INSTANCE_CUSTOM.rgb;
	v_gone = INSTANCE_CUSTOM.a;
}

void fragment() {
	vec3 paint = OUTPUT_IS_SRGB ? v_paint : linear(v_paint);
	float pale = smoothstep(0.0, 0.6, v_gone);
	// the last of it goes dot by dot
	float dots = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (smoothstep(0.6, 1.0, v_gone) > dots) {
		discard;
	}
	ALBEDO = mix(own ? paint : color, haze, pale);
	ROUGHNESS = mix(roughness, 1.0, pale);
	METALLIC = metallic * (1.0 - pale);
	EMISSION = color * glow * (1.0 - pale);
	RIM = 0.15;
	RIM_TINT = 0.7;
}
