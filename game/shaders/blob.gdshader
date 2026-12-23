// Round shadow under a kart, for phones.
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.10, 0.06, 0.2);
	ALPHA = (1.0 - smoothstep(0.72, 0.98, d)) * 0.42;
}
