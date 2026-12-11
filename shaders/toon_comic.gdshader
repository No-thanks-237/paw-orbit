shader_type spatial;
render_mode diffuse_toon, specular_toon, cull_back;

uniform vec4 albedo_color : source_color = vec4(0.95, 0.85, 0.72, 1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_texture = false;
uniform bool use_triplanar = false;
uniform vec2 uv_scale = vec2(1.0, 1.0);

uniform vec4 shadow_tint : source_color = vec4(0.32, 0.28, 0.50, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.94, 0.78, 1.0);
uniform float rim_amount : hint_range(0.0, 1.0) = 0.34;
uniform float rim_threshold : hint_range(0.0, 1.0) = 0.20;
uniform float specular_gloss : hint_range(1.0, 64.0) = 24.0;
uniform float specular_strength : hint_range(0.0, 1.0) = 0.16;
uniform float halftone_strength : hint_range(0.0, 0.5) = 0.18;
uniform float halftone_scale : hint_range(4.0, 40.0) = 12.0;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy : hint_range(0.0, 8.0) = 0.0;
uniform float highlight_pulse : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 base_col = albedo_color.rgb;
	if (use_texture) {
		vec2 sample_uv = UV * uv_scale;
		if (use_triplanar) {
			vec3 an = abs(v_world_normal);
			if (an.y >= an.x && an.y >= an.z) {
				sample_uv = v_world_pos.xz * uv_scale;
			} else if (an.x >= an.z) {
				sample_uv = vec2(v_world_pos.z, -v_world_pos.y) * uv_scale;
			} else {
				sample_uv = vec2(v_world_pos.x, -v_world_pos.y) * uv_scale;
			}
		}
		base_col *= texture(albedo_texture, sample_uv).rgb;
	}
	ALBEDO = base_col;
	ROUGHNESS = 0.78;
	METALLIC = 0.0;

	vec3 em = emission_color.rgb * emission_energy;
	if (highlight_pulse > 0.01) {
		float pulse = 0.65 + 0.35 * sin(TIME * 6.0);
		em += vec3(1.0, 0.88, 0.32) * highlight_pulse * pulse * 0.55;
	}
	EMISSION = em;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	float atten = ATTENUATION;
	float light_intensity = ndotl * atten;

	// Crisp 3-band graphic-novel cel-shading ramp (balanced exposure, rich colors!)
	float band_high = smoothstep(0.36, 0.42, light_intensity);
	float band_mid = smoothstep(-0.04, 0.04, light_intensity);
	float cel = mix(0.26, mix(0.68, 0.96, band_high), band_mid);

	// Subtle comic Ben-Day halftone dots inside shadow regions
	vec2 screen_cell = fract(FRAGCOORD.xy / halftone_scale) - 0.5;
	float dot_dist = length(screen_cell);
	float shadow_mask = 1.0 - band_mid;
	float dot_radius = 0.26 * shadow_mask;
	float halftone = 1.0 - smoothstep(dot_radius - 0.04, dot_radius + 0.04, dot_dist) * halftone_strength;

	vec3 lit_tint = mix(shadow_tint.rgb, vec3(1.0), cel) * halftone;
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * lit_tint * 0.62;

	// Crisp cartoon specular accent
	vec3 half_vec = normalize(LIGHT + VIEW);
	float ndoth = max(dot(NORMAL, half_vec), 0.0);
	float spec = smoothstep(0.88, 0.93, pow(ndoth, specular_gloss)) * step(0.15, light_intensity);
	SPECULAR_LIGHT += LIGHT_COLOR * spec * specular_strength;

	// Clean backlit comic rim highlight
	float rim_dot = 1.0 - max(dot(VIEW, NORMAL), 0.0);
	float rim_mask = smoothstep(0.66, 0.76, rim_dot * pow(max(ndotl + 0.25, 0.0), rim_threshold));
	SPECULAR_LIGHT += rim_color.rgb * rim_mask * rim_amount * atten * 0.28;
}
