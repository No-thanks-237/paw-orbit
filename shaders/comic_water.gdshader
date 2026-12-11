shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;

uniform vec4 shallow_color : source_color = vec4(0.18, 0.68, 0.72, 0.88);
uniform vec4 deep_color : source_color = vec4(0.08, 0.32, 0.45, 0.94);
uniform vec4 foam_color : source_color = vec4(0.86, 0.98, 1.0, 0.96);
uniform float flow_speed = 0.55;

void vertex() {
	float w1 = sin(VERTEX.x * 1.4 + TIME * 2.2) * 0.04;
	float w2 = cos(VERTEX.z * 1.1 - TIME * 1.7) * 0.035;
	VERTEX.y += w1 + w2;
}

void fragment() {
	vec2 uv1 = UV * vec2(8.0, 8.0) + vec2(TIME * flow_speed * 0.25, TIME * flow_speed * 0.45);
	vec2 uv2 = UV * vec2(12.0, 12.0) - vec2(TIME * flow_speed * 0.3, -TIME * flow_speed * 0.2);

	float wave_a = sin(uv1.x * 6.283 + sin(uv1.y * 5.0));
	float wave_b = cos(uv2.y * 6.283 + cos(uv2.x * 4.5));
	float pattern = (wave_a + wave_b) * 0.5;

	// Crisp comic water bands
	float foam_band = step(0.68, pattern);
	float mid_band = step(0.05, pattern);

	vec3 col = mix(deep_color.rgb, shallow_color.rgb, mid_band);
	col = mix(col, foam_color.rgb, foam_band);

	ALBEDO = col;
	ALPHA = mix(deep_color.a, foam_color.a, foam_band);
}
