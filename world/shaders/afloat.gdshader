shader_type spatial;
// Painted things riding the swell off the beach: a slow heave, roll and
// pitch, each out of step with the next by where it is moored.

uniform vec3 paint : source_color = vec3(0.9, 0.88, 0.82);
uniform float heave = 0.05;
uniform float roll = 0.05;

void vertex() {
	float phase = MODEL_MATRIX[3].x * 0.7 + MODEL_MATRIX[3].z * 1.3;
	float a = sin(TIME * 0.9 + phase) * roll;
	float b = sin(TIME * 0.7 + phase * 1.6) * roll * 0.5;
	VERTEX.y += sin(TIME * 1.1 + phase) * heave + VERTEX.x * b + VERTEX.z * a;
	VERTEX.x -= VERTEX.y * b;
	VERTEX.z -= VERTEX.y * a;
}

void fragment() {
	ALBEDO = paint;
	ROUGHNESS = 0.55;
	SPECULAR = 0.3;
}
