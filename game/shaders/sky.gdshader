// Flat paper sky with slow cartoon clouds.
shader_type sky;
uniform vec3 top : source_color;
uniform vec3 low : source_color;
uniform vec3 cloud : source_color;
uniform float stars = 0.0;
uniform vec3 sun_dir = vec3(0.0, 0.0, 0.0); // zero = no rays
uniform vec3 ray_color : source_color = vec3(1.0, 0.95, 0.7);
void sky() {
	float h = clamp(EYEDIR.y, -0.1, 1.0);
	float bands = floor(smoothstep(0.0, 0.75, h) * 7.0 + 0.5) / 7.0;
	vec3 c = mix(low, top, bands);
	if (length(sun_dir) > 0.5) {
		// paper-cut sunbeams that turn slowly around the sleepy sun
		vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), sun_dir));
		vec3 over = cross(sun_dir, side);
		vec2 q = vec2(dot(EYEDIR, side), dot(EYEDIR, over));
		float away = acos(clamp(dot(EYEDIR, sun_dir), -1.0, 1.0));
		float beam = sin(atan(q.y, q.x) * 9.0 + TIME * 0.12);
		c = mix(c, ray_color, smoothstep(-0.02, 0.02, beam) * 0.38 * (1.0 - smoothstep(0.15, 1.15, away)));
		c = mix(c, ray_color, 0.35 * (1.0 - smoothstep(0.26, 0.27, away)) + 0.25 * (1.0 - smoothstep(0.34, 0.35, away)));
	}
	float turn = atan(EYEDIR.x, EYEDIR.z) / 6.28318 + TIME * 0.0006;
	for (int i = 0; i < 3; i++) {
		// each layer: a ring of clouds, whole numbers around the horizon so there is no seam
		float f = float(i);
		float n = 9.0 - f * 2.0;
		float u = fract(turn + f * 0.137) * n;
		float id = floor(u);
		float r1 = fract(sin(id * 12.99 + f * 7.7) * 43758.5);
		float r2 = fract(sin(id * 78.23 + f * 3.1) * 24634.6);
		if (r1 < 0.25) continue;
		float size = mix(0.6, 1.0, r2) * (1.0 - f * 0.12);
		vec2 p = vec2((fract(u) - 0.5) * 6.28318 / n, h - (0.12 + f * 0.17 + r1 * 0.07)) / (size * 0.16);
		float d = 9.0;
		float shade = 9.0;
		for (int k = 0; k < 5; k++) {
			float x = (float(k) - 2.0) * 0.52;
			float r = 0.62 - 0.13 * abs(float(k) - 2.0 + (r2 - 0.5) * 1.6);
			vec2 q = p - vec2(x, r * 0.55);
			d = min(d, length(q) - r);
			shade = min(shade, length(q - vec2(-0.10, 0.16)) - r);
		}
		d = max(d, -p.y);
		float edge = 0.015;
		vec3 belly = mix(cloud, mix(low, top, 0.35), 0.38);
		vec3 puff = mix(cloud, belly, smoothstep(-0.02, 0.02, shade));
		c = mix(c, puff, 1.0 - smoothstep(-edge, edge, d));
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
