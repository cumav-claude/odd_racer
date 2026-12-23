// Inside of a tunnel. UV.x = around (0..1), UV.y = metres along. 0 = knitted sock, 1 = lava cave, 2 = ice cave, 3 = disco.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform int kind = 0;
uniform vec3 col_a : source_color;
uniform vec3 col_b : source_color;
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
void fragment() {
	vec2 p = vec2(UV.x * 9.0, UV.y * 0.21);
	float shade = 0.72 + 0.28 * sin(UV.x * 3.14159);
	vec3 c;
	if (kind == 0) {
		c = mix(col_a, col_b, smoothstep(-0.03, 0.03, sin(UV.y * 0.42)));
		float knit = abs(fract(UV.x * 46.0) - 0.5);
		float row = fract(UV.y * 1.1 + knit * 1.4);
		c *= mix(0.86, 1.0, smoothstep(0.12, 0.2, row));
		c = mix(c, vec3(0.1, 0.06, 0.16), (1.0 - smoothstep(0.03, 0.05, abs(sin(UV.y * 0.42)))) * 0.9);
	} else if (kind == 3) {
		vec2 g3 = vec2(UV.x * 16.0, UV.y * 0.36);
		vec2 id3 = floor(g3); vec2 f3 = abs(fract(g3) - 0.5);
		float r3 = h2(id3).x;
		float beat = pow(0.5 + 0.5 * sin(TIME * 5.0 + r3 * 6.28 + id3.y * 0.6), 3.0);
		vec3 hue = 0.55 + 0.45 * cos(6.2831 * (id3.y * 0.045 - TIME * 0.12 + r3 * 0.18 + vec3(0.0, 0.33, 0.67)));
		c = mix(hue * 0.45, hue * 1.15 + 0.1, beat);
		c = mix(c, vec3(0.08, 0.04, 0.16), step(0.44, max(f3.x, f3.y)));
	} else {
		vec2 g = floor(p); vec2 f = fract(p); float a = 9.0; float b = 9.0; vec2 id = g;
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y)); vec2 r = o + h2(g + o) - f; float d = dot(r, r);
			if (d < a) { b = a; a = d; id = g + o; } else if (d < b) { b = d; }
		}
		float edge = sqrt(b) - sqrt(a); float k = h2(id).x;
		if (kind == 1) {
			float pulse = 0.75 + 0.25 * sin(TIME * 2.0 + UV.y * 0.15);
			c = mix(vec3(0.27, 0.14, 0.36), vec3(0.36, 0.19, 0.42), step(0.5, k));
			c = mix(mix(col_b, col_a, pulse), c, smoothstep(0.06, 0.10, edge));
			c = mix(c, c + vec3(0.35, 0.1, 0.0) * pulse, 1.0 - smoothstep(0.08, 0.35, edge));
		} else {
			c = mix(col_a, col_b, floor(k * 5.0) / 4.0);
			c = mix(vec3(1.0), c, smoothstep(0.03, 0.06, edge));
			c += 0.12 * smoothstep(0.9, 1.0, sin(UV.y * 0.12 - TIME * 1.5 + UV.x * 5.0));
		}
	}
	ALBEDO = c * shade;
}
