shader_type sky;

uniform vec3 sky_top : source_color = vec3(0.24, 0.56, 0.92);
uniform vec3 sky_horizon : source_color = vec3(0.99, 0.84, 0.64);
uniform vec3 ground_color : source_color = vec3(0.28, 0.26, 0.40);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.72);
uniform vec3 cloud_color : source_color = vec3(1.0, 0.98, 0.93);
uniform vec3 cloud_shadow : source_color = vec3(0.76, 0.82, 0.94);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = dir.y;

	// Stepped comic horizon gradient
	float horizon_t = clamp(pow(max(h, 0.0), 0.55), 0.0, 1.0);
	vec3 col = mix(sky_horizon, sky_top, horizon_t);
	if (h < 0.0) {
		col = mix(sky_horizon * 0.85, ground_color, clamp(-h * 3.0, 0.0, 1.0));
	}

	// Stylized cel-shaded puffy clouds
	if (h > 0.05) {
		vec2 cloud_uv = dir.xz / (h + 0.28) * 1.45 + vec2(TIME * 0.012, TIME * 0.005);
		float n = noise(cloud_uv) * 0.6 + noise(cloud_uv * 2.2) * 0.4;
		float cloud_mask = smoothstep(0.56, 0.60, n) * smoothstep(0.05, 0.22, h);
		float cloud_shade = smoothstep(0.62, 0.68, n);
		vec3 c_col = mix(cloud_shadow, cloud_color, cloud_shade);
		col = mix(col, c_col, cloud_mask * 0.92);
	}

	// Crisp comic sun disc with outline halo
	vec3 sun_dir = normalize(LIGHT0_DIRECTION);
	float sun_dot = dot(dir, sun_dir);
	float sun_disc = smoothstep(0.9965, 0.9972, sun_dot);
	float sun_ring = smoothstep(0.991, 0.994, sun_dot) - sun_disc;
	col = mix(col, sun_color * 1.15, sun_ring * 0.45);
	col = mix(col, sun_color * 1.35, sun_disc);

	COLOR = col;
}
