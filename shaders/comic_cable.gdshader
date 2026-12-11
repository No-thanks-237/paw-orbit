shader_type spatial;
render_mode unshaded;

uniform vec4 off_color : source_color = vec4(0.18, 0.16, 0.24, 1.0);
uniform vec4 on_color : source_color = vec4(0.25, 1.0, 0.55, 1.0);
uniform float powered : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float flow = sin(UV.y * 24.0 - TIME * 7.0) * 0.5 + 0.5;
	float pulse = smoothstep(0.35, 0.75, flow);
	vec3 active_col = mix(on_color.rgb * 0.75, on_color.rgb * 1.45, pulse);
	ALBEDO = mix(off_color.rgb, active_col, powered);
}
