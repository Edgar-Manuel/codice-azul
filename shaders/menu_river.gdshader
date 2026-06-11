shader_type canvas_item;

// Fondo animado del menú principal: corrientes de "río" abstractas
// fluyendo en azules profundos, con motas de luz a la deriva.

uniform vec3 color_deep : source_color = vec3(0.02, 0.04, 0.10);
uniform vec3 color_mid : source_color = vec3(0.07, 0.13, 0.28);
uniform vec3 color_glow : source_color = vec3(0.35, 0.55, 0.95);
uniform float flow_speed : hint_range(0.0, 2.0) = 0.25;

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
	for (int i = 0; i < 5; i++) {
		v += a * vnoise(p);
		p = p * 2.07 + vec2(19.3, 47.1);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * flow_speed;

	// Corrientes: ruido dominio-deformado fluyendo en diagonal
	vec2 p = uv * vec2(3.0, 2.0);
	float warp = fbm(p * 1.5 + vec2(0.0, -t * 0.7));
	float current = fbm(p + vec2(warp * 0.8, -t) + vec2(warp, 0.0));

	// Gradiente vertical base (más oscuro abajo)
	vec3 col = mix(color_mid, color_deep, smoothstep(0.0, 1.0, uv.y));

	// Vetas luminosas de la corriente
	float streak = smoothstep(0.45, 0.85, current);
	col = mix(col, color_glow, streak * 0.22);

	// Motas de luz a la deriva (casas lejanas / luciérnagas)
	vec2 grid = vec2(24.0, 14.0);
	vec2 cell = floor(uv * grid);
	float spark_seed = hash21(cell);
	vec2 cell_uv = fract(uv * grid) - 0.5;
	cell_uv.x += sin(t * 2.0 + spark_seed * 6.28) * 0.25;
	float spark = smoothstep(0.10, 0.0, length(cell_uv));
	float twinkle = 0.5 + 0.5 * sin(t * 3.0 + spark_seed * 40.0);
	col += color_glow * spark * twinkle * step(0.92, spark_seed) * 0.8;

	// Viñeta suave
	float vig = smoothstep(1.25, 0.45, length(uv - 0.5) * 1.6);
	col *= 0.55 + 0.45 * vig;

	COLOR = vec4(col, 1.0);
}
