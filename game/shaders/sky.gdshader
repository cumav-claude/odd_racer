// Flat paper sky with slow cartoon clouds.
shader_type sky;
uniform vec3 top : source_color;
uniform vec3 low : source_color;
uniform vec3 cloud : source_color;
void sky() {
	float h = clamp(EYEDIR.y, -0.1, 1.0);
	float bands = floor(smoothstep(0.0, 0.75, h) * 7.0 + 0.5) / 7.0;
	vec3 c = mix(low, top, bands);
	float a = atan(EYEDIR.x, EYEDIR.z) + TIME * 0.004;
	for (int i = 0; i < 2; i++) {
		float f = float(i);
		float base = 0.13 + f * 0.17;
		float puff = abs(sin(a * (7.0 + f * 2.0) + f * 2.0)) * 0.05 + abs(sin(a * (17.0 - f * 4.0))) * 0.022;
		float gate = smoothstep(0.1, 0.5, sin(a * (3.0 + f) + f * 1.7));
		float up = smoothstep(0.0, 0.004, base + puff * gate - h) * smoothstep(0.0, 0.004, h - base + 0.006 * gate) * step(0.02, gate);
		c = mix(c, cloud, up * 0.85);
	}
	COLOR = c;
}
