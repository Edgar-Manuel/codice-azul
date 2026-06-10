shader_type spatial;

// Shader de pixelización para Remy
// Revela gradualmente la "cara" del jugador

uniform float pixelation_amount : hint_range(0.0, 1.0) = 0.0;
uniform float pixel_size : hint_range(1.0, 50.0) = 10.0;
// hint_default_white: sin textura asignada, el color resultante es base_color
// (antes se muestreaba un sampler sin asignar, con resultado indefinido)
uniform sampler2D albedo_texture : source_color, hint_default_white;
uniform vec4 base_color : source_color = vec4(0.5, 0.5, 0.8, 1.0);

varying vec2 vertex_uv;

void vertex() {
	vertex_uv = UV;
}

void fragment() {
	vec2 uv = vertex_uv;

	// Aplicar pixelación basada en el amount
	if (pixelation_amount > 0.01) {
		// Calcular tamaño de pixel basado en amount
		float effective_pixel_size = pixel_size * pixelation_amount;

		// Pixelar UV
		vec2 pixelated_uv = floor(uv * 100.0 / effective_pixel_size) * effective_pixel_size / 100.0;
		uv = mix(uv, pixelated_uv, pixelation_amount);
	}

	// Muestrear textura (blanca por defecto) modulada por el color base
	vec4 tex_color = texture(albedo_texture, uv) * base_color;

	// Intensificar el color base con la pixelación
	vec4 final_color = mix(tex_color, base_color, pixelation_amount * 0.5);

	// Output
	ALBEDO = final_color.rgb;
	ALPHA = final_color.a;

	// Añadir emisión cuando está muy pixelado (efecto de "revelación")
	if (pixelation_amount > 0.7) {
		EMISSION = vec3(0.3, 0.3, 0.5) * (pixelation_amount - 0.7) * 3.0;
	}
}
