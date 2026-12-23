// Flat paper sky with slow cartoon clouds.
shader_type sky;
uniform vec3 top : source_color;
uniform vec3 low : source_color;
uniform vec3 cloud : source_color;
uniform float stars = 0.0;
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
	if (stars > 0.0) {
		vec2 g = vec2(atan(EYEDIR.x, EYEDIR.z) * 26.0, asin(h) * 30.0);
		vec2 id = floor(g); vec2 f = fract(g) - 0.5;
		float r = fract(sin(dot(id, vec2(12.99, 78.23))) * 43758.5);
		vec2 o = (vec2(fract(r * 17.0), fract(r * 31.0)) - 0.5) * 0.6;
		float d = abs(f.x - o.x) + abs(f.y - o.y);
		float size = step(0.72, r) * (0.10 + 0.10 * fract(r * 53.0)) * (0.7 + 0.3 * sin(TIME * 2.0 + r * 40.0));
		c = mix(c, vec3(1.0, 0.95, 0.75), step(d, size) * stars * smoothstep(0.06, 0.2, h));
	}
	COLOR = c;
}
