// Cartoon exhaust flame on a cone. UV.y = 0 at the tip.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float power = 0.0;
void vertex() {
	float back = 1.0 - UV.y; // 1 at the tip
	VERTEX.xz *= 1.0 + 0.18 * sin(TIME * 41.0 + back * 7.0);
	VERTEX.xz += vec2(sin(TIME * 33.0 + back * 5.0), cos(TIME * 27.0 + back * 4.0)) * 0.12 * back;
}
void fragment() {
	float v = UV.y + sin(UV.x * 25.0 + TIME * 30.0) * 0.07;
	vec3 c = mix(vec3(0.95, 0.22, 0.25), vec3(1.0, 0.62, 0.12), smoothstep(0.30, 0.34, v));
	c = mix(c, vec3(1.0, 0.95, 0.55), smoothstep(0.60, 0.64, v));
	if (v < 0.06) discard;
	ALBEDO = c;
}
