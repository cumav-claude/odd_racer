// Flat paper sky with slow cartoon clouds.
shader_type sky;
uniform vec3 top : source_color;
uniform vec3 low : source_color;
uniform vec3 cloud : source_color;
uniform float stars = 0.0;
uniform int layers = 3;
uniform vec3 far_hills : source_color = vec3(0.5, 0.6, 0.9);
uniform int hill_kind = 0; // 0 round hills, 1 table mountains, 2 snowy peaks, 3 circus tents
uniform vec2 rainbow = vec2(0.0); // direction on the ground, zero = none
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
	for (int i = 0; i < layers; i++) {
		// each layer: a ring of clouds, whole numbers around the horizon so there is no seam
		float f = float(i);
		float n = 9.0 - f * 2.0;
		float u = fract(turn + f * 0.137) * n;
		float id = floor(u);
		float r1 = fract(sin(id * 12.99 + f * 7.7) * 43758.5);
		float r2 = fract(sin(id * 78.23 + f * 3.1) * 24634.6);
		if (r1 < 0.25) continue;
		float size = mix(0.6, 1.0, r2) * (1.0 - f * 0.12);
		vec2 p = vec2((fract(u) - 0.5) * 6.28318 / n, h - (0.20 + f * 0.17 + r1 * 0.07)) / (size * 0.16);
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
	if (length(rainbow) > 0.1) {
		vec3 rd = normalize(vec3(rainbow.x, -0.05, rainbow.y));
		float bow = (acos(clamp(dot(EYEDIR, rd), -1.0, 1.0)) - 0.44) / 0.085;
		if (bow > 0.0 && bow < 1.0) {
			float band = floor(bow * 6.0) / 5.0;
			vec3 hue = 0.62 + 0.38 * cos(6.2831 * (0.80 * (1.0 - band) + vec3(0.0, 0.67, 0.33)));
			c = mix(c, hue, 0.62 * smoothstep(0.0, 0.06, bow) * (1.0 - smoothstep(0.94, 1.0, bow)));
		}
	}
	// paper mountains, three sheets deep
	float ang = atan(EYEDIR.x, EYEDIR.z);
	for (int i = 0; i < layers; i++) {
		float f = float(i);
		float a2 = ang + f * 1.3;
		float r = 0.0;
		float cap = -1.0;
		if (hill_kind == 0) {
			r = 0.055 + 0.03 * sin(a2 * 5.0) + 0.02 * sin(a2 * 11.0 + 1.0) + 0.012 * sin(a2 * 23.0);
		} else if (hill_kind == 1) {
			float w = sin(a2 * 6.0) + 0.6 * sin(a2 * 13.0 + 2.0);
			r = 0.035 + 0.075 * smoothstep(0.1, 0.35, w) + 0.03 * smoothstep(0.9, 1.05, w) + 0.006 * sin(a2 * 60.0);
		} else if (hill_kind == 2) {
			float z = abs(fract(a2 * 2.0690) - 0.5) * 2.0;
			float z2 = abs(fract(a2 * 5.0929 + 0.3) - 0.5) * 2.0;
			r = 0.03 + 0.11 * z + 0.05 * z2;
			cap = 0.105 + 0.012 * sin(a2 * 70.0) + 0.012 * abs(fract(a2 * 14.0) - 0.5);
		} else {
			float z = 1.0 - abs(fract(a2 * 1.9099) - 0.5) * 2.0;
			r = 0.03 + 0.10 * z * z + 0.014 * step(0.985, z);
		}
		r *= 1.25 - f * 0.32;
		float cover = 1.0 - smoothstep(-0.0012, 0.0012, EYEDIR.y - r);
		vec3 tone = mix(far_hills, low, 0.62 - f * 0.24);
		if (hill_kind == 3) tone = mix(tone, tone * 1.35 + 0.03, step(0.0, sin(a2 * 48.0)));
		if (cap > 0.0) tone = mix(tone, mix(vec3(1.0), low, 0.25 - f * 0.1), step(cap * (1.25 - f * 0.32), EYEDIR.y));
		c = mix(c, tone, cover);
	}
	if (stars > 0.0) {
		vec2 g = vec2(atan(EYEDIR.x, EYEDIR.z) * 26.0, asin(h) * 30.0);
		vec2 id = floor(g); vec2 f = fract(g) - 0.5;
		float r = fract(sin(dot(id, vec2(12.99, 78.23))) * 43758.5);
		vec2 o = (vec2(fract(r * 17.0), fract(r * 31.0)) - 0.5) * 0.6;
		float d = abs(f.x - o.x) + abs(f.y - o.y);
		float size = step(0.72, r) * (0.10 + 0.10 * fract(r * 53.0)) * (0.7 + 0.3 * sin(TIME * 2.0 + r * 40.0));
		c = mix(c, vec3(1.0, 0.95, 0.75), step(d, size) * stars * smoothstep(0.17, 0.3, h));
	}
	COLOR = c;
}
