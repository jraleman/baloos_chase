shader_type spatial;

uniform vec4 grass : source_color = vec4(0.37, 0.57, 0.29, 1.0);
uniform vec4 cut_grass : source_color = vec4(0.52, 0.68, 0.34, 1.0);
varying vec2 field;

void vertex() {
	field = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// Broad mower passes show travel distance without suggesting a lane or obstacle.
	float stripe = sin(field.y * 0.86 + field.x * 0.10);
	float pass = smoothstep(-0.24, 0.24, stripe);
	float edge = smoothstep(3.7, 5.1, abs(field.x));
	ALBEDO = mix(grass.rgb, cut_grass.rgb, 0.20 + 0.68 * pass) * (1.0 - 0.18 * edge);
	ROUGHNESS = 1.0;
	SPECULAR = 0.12;
}
