shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 color : source_color;
uniform vec3 tip : source_color;
varying float flying;
void vertex() {
	flying = INSTANCE_CUSTOM.y;
	float beat = sin(TIME * 17.0 + INSTANCE_CUSTOM.x * 9.0);
	VERTEX.y += UV.x * mix(-0.55, beat * 1.0, flying);
	VERTEX.x *= 1.0 - UV.x * (1.0 - flying) * 0.7;
	VERTEX.y += (1.0 - flying) * 0.12 * abs(sin(TIME * 3.0 + INSTANCE_CUSTOM.x * 20.0));
}
void fragment() {
	vec3 c = mix(color, tip, smoothstep(0.42, 0.46, UV.x));
	c = mix(c, vec3(0.1, 0.06, 0.16), smoothstep(0.86, 0.9, UV.x));
	c = mix(c, vec3(1.0, 0.6, 0.1), step(0.9, UV.y));
	ALBEDO = FRONT_FACING ? c : c * 0.86;
}
