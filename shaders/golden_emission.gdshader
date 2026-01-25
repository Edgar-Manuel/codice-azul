shader_type spatial;

// Shader de emisión dorada para casas protegidas
// Pulsa suavemente con luz dorada

uniform vec4 base_color : source_color = vec4(1.0, 0.84, 0.0, 1.0);
uniform vec4 emission_color : source_color = vec4(1.0, 0.9, 0.5, 1.0);
uniform float emission_strength : hint_range(0.0, 2.0) = 0.5;
uniform float pulse_speed : hint_range(0.0, 5.0) = 1.0;
uniform float metallic : hint_range(0.0, 1.0) = 0.3;
uniform float roughness : hint_range(0.0, 1.0) = 0.6;

void fragment() {
	// Color base dorado
	ALBEDO = base_color.rgb;

	// Emisión pulsante
	float pulse = sin(TIME * pulse_speed) * 0.5 + 0.5;
	float emission_intensity = emission_strength * (0.7 + pulse * 0.3);

	EMISSION = emission_color.rgb * emission_intensity;

	// Propiedades metálicas
	METALLIC = metallic;
	ROUGHNESS = roughness;
}
