shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0);
void fragment() {
	float edge = smoothstep(0.72, 0.80, UV.y);
	ALBEDO = mix(mix(color, vec3(1.0), 0.75 * (1.0 - smoothstep(0.18, 0.3, UV.y))), color * 0.55, edge);
	ALPHA = smoothstep(0.0, 0.5, UV.x) * 0.92;
}
