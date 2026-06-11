shader_type spatial;
render_mode cull_back;

// Terreno del valle del río — splat procedural sin texturas externas:
// hierba con variación de tono, parches de tierra, roca por pendiente
// y banda de orilla húmeda junto al agua.

uniform vec3 grass_a : source_color = vec3(0.14, 0.26, 0.11);
uniform vec3 grass_b : source_color = vec3(0.24, 0.36, 0.15);
uniform vec3 dirt_color : source_color = vec3(0.30, 0.22, 0.15);
uniform vec3 rock_color : source_color = vec3(0.40, 0.40, 0.44);
uniform vec3 shore_color : source_color = vec3(0.36, 0.33, 0.25);
uniform float water_level = -0.35;

varying vec3 world_pos;
varying vec3 world_normal;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.13 + vec2(13.5, 7.3);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float macro = fbm(world_pos.xz * 0.045);
	float detail = vnoise(world_pos.xz * 0.9);

	// Base de hierba con variación de tono a gran escala
	vec3 col = mix(grass_a, grass_b, macro);

	// Parches de tierra (caminos naturales, claros)
	float dirt_mask = smoothstep(0.56, 0.74, fbm(world_pos.xz * 0.06 + 13.7));
	col = mix(col, dirt_color, dirt_mask * 0.75);

	// Roca en pendientes pronunciadas (colinas laterales)
	float slope = 1.0 - world_normal.y;
	float rock_mask = smoothstep(0.22, 0.42, slope + (detail - 0.5) * 0.08);
	col = mix(col, rock_color, rock_mask);

	// Orilla húmeda junto al agua
	float shore = 1.0 - smoothstep(water_level + 0.08, water_level + 0.6, world_pos.y);
	shore = clamp(shore, 0.0, 1.0);
	col = mix(col, shore_color, shore * 0.85);

	// Micro-variación para romper la uniformidad
	col *= 0.90 + detail * 0.20;

	ALBEDO = col;
	// La orilla mojada brilla; el resto es mate
	ROUGHNESS = mix(0.95, 0.45, shore);
	SPECULAR = 0.3;
}
