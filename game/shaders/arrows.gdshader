// Boost pads and ramps: chevrons that run forward.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 col_a : source_color = vec3(1.0, 0.75, 0.15);
uniform vec3 col_b : source_color = vec3(0.95, 0.25, 0.35);
uniform float speed = 1.6;
uniform float rows = 2.0;
void fragment() {
	float v = UV.y * rows - abs(UV.x - 0.5) * 1.1 - TIME * speed;
	vec3 c = mix(col_a, col_b, smoothstep(-0.05, 0.05, sin(v * 6.2831)));
	vec2 e = min(UV, 1.0 - UV);
	c = mix(vec3(0.045, 0.03, 0.07), c, step(0.035, min(e.x, e.y * 1.3)));
	ALBEDO = c;
}
