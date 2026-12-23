// A stream of tears.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 col_a : source_color;
uniform vec3 col_b : source_color;
void fragment() {
	float x = UV.x;
	float streak = sin(x * 21.0 + sin(UV.y * 0.35 - TIME * 2.0) * 1.2) + sin(UV.y * 1.5 - TIME * 11.0 + x * 9.0) * 0.7;
	vec3 c = mix(col_a, col_b, smoothstep(0.75, 0.85, streak));
	float edge = min(x, 1.0 - x) + sin(UV.y * 1.3 - TIME * 8.0) * 0.012;
	c = mix(col_b, c, smoothstep(0.09, 0.11, edge));
	ALBEDO = mix(vec3(0.045, 0.03, 0.07), c, smoothstep(0.025, 0.04, edge));
}
