shader_type spatial;
// Gracia Catalan facade shader (docs/ART_DIRECTION.md): warm stucco with
// plaster grain, ground-floor stone plinth & arched shopfronts, upper balcony
// doors with green wooden persianes shutters, wrought-iron railings, cornice.

uniform vec3 wall_color : source_color = vec3(0.86, 0.73, 0.57);
uniform vec3 plinth_color : source_color = vec3(0.68, 0.62, 0.54);
uniform vec3 shutter_color : source_color = vec3(0.24, 0.42, 0.29);
uniform vec3 iron_color : source_color = vec3(0.14, 0.16, 0.20);
uniform vec3 roof_color : source_color = vec3(0.68, 0.36, 0.26);
uniform vec3 glass_color : source_color = vec3(0.16, 0.24, 0.36);
uniform float floor_height = 3.2;
uniform float bay_width = 3.2;
uniform float evening : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_nor;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Roof surface: warm terracotta clay tiles
	if (v_world_nor.y > 0.6) {
		vec2 ruv = v_world_pos.xz * 1.4;
		float rib = 0.5 + 0.5 * sin(ruv.x * 6.28318);
		float tile = (hash21(floor(ruv)) - 0.5) * 0.08;
		ALBEDO = roof_color * (0.92 + 0.12 * rib + tile);
		ROUGHNESS = 0.84;
	} else {
		// Horizontal facade coordinate along the wall
		float along = abs(v_world_nor.x) > 0.5 ? v_world_pos.z : v_world_pos.x;
		float y = max(v_world_pos.y - 0.15, 0.0);
		float bay_i = floor(along / bay_width);
		float flr_i = floor(y / floor_height);
		float bx = fract(along / bay_width);
		float fy = fract(y / floor_height);
		float plaster = (hash21(floor(vec2(along, y) * 6.0)) - 0.5) * 0.04;
		float band = smoothstep(0.0, 0.08, fy) * (1.0 - smoothstep(0.92, 1.0, fy));
		vec3 col = wall_color * (0.96 + 0.04 * band + plaster);
		float rough = 0.88;
		vec3 emit = vec3(0.0);

		if (flr_i < 1.0) {
			// Ground floor: warm stone plinth + arched shopfront bay
			col = plinth_color * (0.95 + plaster);
			float in_arch = step(0.18, bx) * step(bx, 0.82) * step(0.06, fy) * step(fy, 0.82);
			float arch_top = length(vec2((bx - 0.5) * 3.1, max(fy - 0.58, 0.0) * 4.2));
			if (in_arch > 0.5 && arch_top < 1.0) {
				col = mix(glass_color, vec3(0.98, 0.80, 0.46), 0.22 + 0.55 * evening);
				emit = vec3(1.15, 0.76, 0.30) * evening;
				rough = 0.25;
			}
			// Stone cornice line above ground floor
			if (fy > 0.90) {
				col = plinth_color * 1.12;
			}
		} else {
			// Upper floors: tall Catalan balcony door + green persianes + iron railing
			float in_win = step(0.26, bx) * step(bx, 0.74) * step(0.14, fy) * step(fy, 0.84);
			if (in_win > 0.5) {
				float rnd = hash21(vec2(bay_i, flr_i));
				// Persianes rolled down partially or open
				float blind_cut = mix(0.35, 0.82, rnd);
				if (fy > blind_cut || abs(bx - 0.5) > 0.16) {
					float slat = 0.85 + 0.15 * sin(fy * 110.0);
					col = shutter_color * slat;
					rough = 0.72;
				} else {
					col = mix(glass_color, vec3(0.98, 0.82, 0.48), evening * step(0.45, rnd) * 0.65);
					rough = 0.2;
					if (rnd > 0.45) {
						float warmth = 0.75 + 0.45 * fract(rnd * 13.7);
						emit = vec3(1.25, 0.80, 0.32) * evening * warmth;
					}
				}
			}
			// Wrought-iron balcony railing across lower third of bay
			if (bx > 0.16 && bx < 0.84 && fy > 0.08 && fy < 0.36) {
				float bars = step(0.75, fract(bx * 18.0));
				float rail = step(0.32, fy) + step(fy, 0.11);
				if (bars > 0.5 || rail > 0.5) {
					col = iron_color;
					rough = 0.45;
				}
			}
			// Subtle floor slab stringcourse
			if (fy < 0.06) {
				col = wall_color * 1.08;
			}
		}
		ALBEDO = col;
		ROUGHNESS = rough;
		EMISSION = emit;
	}
}
