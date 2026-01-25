shader_type canvas_item;

// Shader de glitch para Protocol47
// Crea efectos de distorsión digital

uniform float glitch_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float time_speed : hint_range(0.0, 10.0) = 1.0;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

// Función de ruido simple
float random(vec2 co) {
	return fract(sin(dot(co.xy, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;

	if (glitch_intensity > 0.01) {
		float time = TIME * time_speed;

		// Glitch horizontal (líneas desplazadas)
		float glitch_line = random(vec2(floor(uv.y * 100.0), floor(time * 10.0)));
		if (glitch_line > 1.0 - glitch_intensity * 0.3) {
			float shift = (random(vec2(time, uv.y)) - 0.5) * glitch_intensity * 0.1;
			uv.x += shift;
		}

		// Glitch de bloques
		vec2 block_uv = floor(uv * vec2(20.0, 15.0)) / vec2(20.0, 15.0);
		float block_glitch = random(vec2(block_uv.x, block_uv.y + floor(time * 5.0)));
		if (block_glitch > 1.0 - glitch_intensity * 0.2) {
			uv.x += (random(vec2(time, block_uv.y)) - 0.5) * glitch_intensity * 0.05;
		}

		// Separación de canales RGB (chromatic aberration)
		float aberration = glitch_intensity * 0.01;
		vec4 color_r = texture(screen_texture, uv + vec2(aberration, 0.0));
		vec4 color_g = texture(screen_texture, uv);
		vec4 color_b = texture(screen_texture, uv - vec2(aberration, 0.0));

		vec4 glitched_color = vec4(color_r.r, color_g.g, color_b.b, 1.0);

		// Ruido digital
		float noise = random(uv + vec2(time * 10.0, 0.0));
		glitched_color.rgb += vec3(noise * glitch_intensity * 0.1);

		COLOR = glitched_color;
	} else {
		COLOR = texture(screen_texture, uv);
	}
}
