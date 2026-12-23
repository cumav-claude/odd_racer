shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 tint;
void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float flap = abs(sin(TIME * (9.0 + r.x * 5.0) + r.y * 6.0));
	VERTEX = vec3(VERTEX.x * (0.25 + 0.75 * flap), abs(VERTEX.x) * (1.0 - flap) * 0.9, VERTEX.y);
	float t = TIME * (0.5 + r.z * 0.6) + r.x * 20.0;
	VERTEX += vec3(sin(t) * 2.4, sin(t * 2.3) * 0.8, cos(t * 0.8) * 2.4);
	tint = 0.62 + 0.38 * cos(6.283 * (r.y + vec3(0.0, 0.35, 0.65)));
}
void fragment() {
	// two round wings with an ink edge
	vec2 p = vec2(abs(UV.x - 0.5) * 2.0, UV.y);
	float d = min(length((p - vec2(0.55, 0.34)) * vec2(1.0, 1.35)) - 0.40, length((p - vec2(0.42, 0.74)) * vec2(1.1, 1.3)) - 0.27);
	if (d > 0.0) discard;
	vec3 c = mix(tint, vec3(1.0), 1.0 - smoothstep(0.10, 0.12, length(p - vec2(0.58, 0.32))));
	ALBEDO = mix(c, vec3(0.1, 0.06, 0.16), smoothstep(-0.08, -0.06, d));
}
