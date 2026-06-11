shader_type canvas_item;

// Overlay de interferencia para Protocol47 / Isla del Debug.
// IMPORTANTE: NO copia la pantalla (sin hint_screen_texture). Dibuja bandas
// de interferencia y ruido con alpha — si algo falla, el peor caso es un
// overlay tenue, nunca una pantalla blanca opaca tapando el juego.

uniform float glitch_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float time_speed : hint_range(0.0, 10.0) = 1.0;
uniform vec3 tint : source_color = vec3(0.6, 0.9, 1.0);

float random(vec2 co) {
	return fract(sin(dot(co.xy, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	if (glitch_intensity < 0.01) {
		COLOR = vec4(0.0);
	} else {
		vec2 uv = UV;
		float t = TIME * time_speed;
		float alpha = 0.0;
		vec3 col = tint;

		// Bandas horizontales de interferencia que parpadean
		float band_seed = random(vec2(floor(uv.y * 90.0), floor(t * 8.0)));
		if (band_seed > 1.0 - glitch_intensity * 0.25) {
			alpha = 0.10 + random(vec2(t, uv.y)) * 0.12;
			col = mix(tint, vec3(1.0, 0.4, 0.4), step(0.7, random(vec2(uv.y, t))));
		}

		// Chispas de píxeles corruptos
		vec2 block = floor(uv * vec2(64.0, 36.0));
		float spark = random(block + vec2(floor(t * 12.0), 0.0));
		if (spark > 1.0 - glitch_intensity * 0.04) {
			alpha = max(alpha, 0.35);
			col = vec3(0.9, 1.0, 1.0);
		}

		// Ruido fino general, muy sutil
		float grain = random(uv * 400.0 + vec2(t * 50.0, 0.0));
		alpha = max(alpha, grain * glitch_intensity * 0.05);

		COLOR = vec4(col, alpha * clamp(glitch_intensity, 0.0, 1.0));
	}
}
