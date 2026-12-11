shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;

uniform vec4 outline_color : source_color = vec4(0.08, 0.06, 0.13, 1.0);
uniform float outline_width : hint_range(0.002, 0.12) = 0.024;
uniform float distance_scale : hint_range(0.0, 0.02) = 0.0022;

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float dist = distance(CAMERA_POSITION_WORLD, world_pos);
	float scaled_width = clamp(outline_width + dist * distance_scale, outline_width, outline_width * 3.2);
	VERTEX += normalize(NORMAL) * scaled_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
