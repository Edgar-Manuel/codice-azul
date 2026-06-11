shader_type spatial;
render_mode specular_schlick_ggx, cull_back;

// Agua del río — opaca con color por profundidad analítica para que
// funcione con SSR (las reflexiones de pantalla ignoran transparentes).
// El perfil del lecho es conocido (mismas constantes que TerrainSystem),
// así que la profundidad se calcula sin leer el depth buffer.

uniform vec3 shallow_color : source_color = vec3(0.16, 0.42, 0.50);
uniform vec3 deep_color : source_color = vec3(0.015, 0.10, 0.24);
uniform vec3 foam_color : source_color = vec3(0.88, 0.95, 1.0);
uniform float river_inner = 4.0;   // |x| donde empieza la pendiente del lecho
uniform float river_outer = 9.0;   // |x| donde el lecho llega a la orilla
uniform float river_depth = 1.2;   // profundidad máxima del lecho
uniform float water_level = -0.35;
uniform float flow_speed = 0.55;   // el río fluye hacia -Z
uniform float wave_scale = 0.32;
uniform float wave_strength = 0.16;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.04;

varying vec3 world_pos;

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
		p = p * 2.17 + vec2(31.4, 17.7);
		a *= 0.5;
	}
	return v;
}

// Profundidad del agua según el perfil del lecho del río
float bed_depth(float x) {
	float s = smoothstep(river_inner, river_outer, abs(x));
	float bed_y = -river_depth * (1.0 - s);
	return max(water_level - bed_y, 0.0);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME;
	VERTEX.y += sin(world_pos.z * 0.55 + t * 1.6) * 0.035
		+ sin(world_pos.x * 0.9 + t * 1.1) * 0.022;
}

void fragment() {
	vec2 p = world_pos.xz * wave_scale;
	float t = TIME;

	// Dos capas de ruido desplazándose con el flujo del río
	vec2 flow = vec2(0.0, t * flow_speed);
	float n1 = fbm(p + flow);
	float n2 = fbm(p * 1.7 + flow * 1.35 + 5.2);

	// Normal perturbada por el gradiente del ruido
	float e = 0.08;
	vec2 grad = vec2(
		fbm(p + vec2(e, 0.0) + flow) - n1,
		fbm(p + vec2(0.0, e) + flow) - n1
	);
	vec3 n_world = normalize(vec3(
		-grad.x * wave_strength * 14.0,
		1.0,
		-grad.y * wave_strength * 14.0
	));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);

	// Color por profundidad
	float depth = bed_depth(world_pos.x);
	float depth_mix = clamp(depth / (river_depth * 0.8), 0.0, 1.0);
	vec3 col = mix(shallow_color, deep_color, depth_mix);

	// Espuma: en la orilla (agua somera) y en crestas de las olas
	float shore_foam = 1.0 - smoothstep(0.0, 0.22, depth);
	float crest_foam = smoothstep(0.70, 0.86, n2) * 0.35;
	float foam = clamp(shore_foam + crest_foam, 0.0, 1.0);
	foam *= smoothstep(0.30, 0.72, fbm(p * 3.1 + flow * 2.0));

	ALBEDO = mix(col, foam_color, foam);
	ROUGHNESS = mix(roughness_value, 0.5, foam);
	SPECULAR = 0.5;
	METALLIC = 0.0;
}
