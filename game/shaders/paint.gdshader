// Worn arrows painted on the road, blinking one after the other.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec3 color : source_color;
uniform float side = 1.0;
uniform float delay = 0.0;
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 9.0 * side, (UV.y - 0.5) * 4.4);
	float a = 0.0;
	for (int i = -1; i <= 1; i++) {
		float v = p.x + float(i) * 2.9 + abs(p.y) * 0.75 - 0.8;
		a = max(a, 1.0 - smoothstep(0.55, 0.62, abs(v)));
	}
	a *= 1.0 - smoothstep(1.9, 1.96, abs(p.y));
	a *= smoothstep(-0.75, -0.55, sin(UV.x * 31.0 + sin(UV.y * 9.0) * 2.0) * sin(UV.y * 17.0 + UV.x * 5.0));
	ALBEDO = color;
	ALPHA = a * (0.55 + 0.4 * step(0.6, fract(TIME * 0.9 - delay)));
}
