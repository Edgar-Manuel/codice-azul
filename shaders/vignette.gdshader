shader_type canvas_item;

// Vignette effect for subtle edge darkening
// Applied as screen overlay for atmospheric depth

uniform float vignette_intensity : hint_range(0.0, 1.0) = 0.3;
uniform float vignette_radius : hint_range(0.0, 2.0) = 0.8;
uniform float vignette_softness : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	// Get distance from center
	vec2 uv = UV - vec2(0.5);
	float dist = length(uv);

	// Calculate vignette
	float vignette = smoothstep(vignette_radius, vignette_radius - vignette_softness, dist);
	vignette = mix(1.0, vignette, vignette_intensity);

	// Get screen texture
	vec4 screen_color = texture(TEXTURE, UV);

	// Apply vignette
	COLOR = vec4(screen_color.rgb * vignette, screen_color.a);
}
