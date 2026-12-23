// UV.x = metres right of the centre line, UV.y = metres along the lap.
shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
uniform vec3 road : source_color;
uniform vec3 kerb_a : source_color;
uniform vec3 kerb_b : source_color;
uniform vec3 fog : source_color;
uniform float half_width = 11.0;
uniform int kind = 0; // 0 darned asphalt, 1 cracked lava rock, 2 ice, 3 carnival
varying float bridge;
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
// distance to the nearest cell border, and a number for the cell
vec2 cells(vec2 p) {
	vec2 g = floor(p); vec2 f = fract(p); float a = 9.0; float b = 9.0; float id = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y)); vec2 r = o + h2(g + o) - f; float d = dot(r, r);
		if (d < a) { b = a; a = d; id = h2(g + o).x; } else if (d < b) { b = d; }
	}
	return vec2(sqrt(b) - sqrt(a), id);
}
uniform float cloud_shade = 0.0;
varying vec3 wp;
void vertex() { bridge = COLOR.r; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
const vec3 INK = vec3(0.045, 0.03, 0.07);
void fragment() {
	float x = abs(UV.x);
	float aa = fwidth(UV.x) + 0.02;
	vec3 c = road;
	float speck = sin(UV.y * 1.3 + sin(UV.x * 1.9) * 2.0) * sin(UV.x * 1.7 + UV.y * 0.35);
	c = mix(c, road * 1.13, smoothstep(0.90, 0.93, speck));
	c = mix(c, road * 0.86, smoothstep(0.0, 1.0, x / half_width) * 0.5);
	float near = 1.0 - smoothstep(60.0, 130.0, length(VERTEX)); // fine detail fades before it flickers
	if (bridge > 0.5) {
		// wooden planks with nails
		float n = UV.y / 1.7;
		float id = floor(n);
		float r = h2(vec2(id, 3.0)).x;
		vec3 wood = mix(vec3(0.80, 0.55, 0.36), vec3(0.67, 0.43, 0.30), r);
		if (kind == 1) wood *= vec3(0.70, 0.52, 0.55);
		if (kind == 2) wood = mix(wood, vec3(0.80, 0.88, 1.0), 0.45);
		if (kind == 3) wood = mix(wood * 0.5, vec3(0.35, 0.22, 0.62), 0.6);
		wood *= 1.0 - 0.10 * smoothstep(0.75, 0.8, sin(UV.x * 0.9 + r * 20.0 + sin(n * 6.283) * 0.3)) * near;
		float gap = abs(fract(n) - 0.5);
		c = mix(wood, INK, smoothstep(0.455, 0.475, gap) * mix(0.35, 0.85, near));
		vec2 nail = vec2(abs(x - (half_width - 2.6)), (fract(n) - 0.5) * 1.7);
		c = mix(INK, c, mix(1.0, smoothstep(0.12, 0.15, length(nail)), near));
	} else if (kind == 0) {
		// holes in the road are darned, like socks
		vec2 q = vec2(UV.x / 7.3, UV.y / 13.0);
		vec2 id = floor(q); vec2 r = h2(id + 7.0);
		if (r.x > 0.62) {
			vec2 p = (fract(q) - 0.5 - (r - 0.5) * 0.3) * vec2(7.3, 13.0);
			float a = (r.y - 0.5) * 1.2; p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
			vec2 size = vec2(1.3, 1.9);
			float d = max(abs(p.x) - size.x, abs(p.y) - size.y);
			vec3 cloth = mix(road * 0.8, mix(kerb_a, road, 0.55), step(0.5, r.y));
			c = mix(c, cloth, 1.0 - smoothstep(0.0, 0.05, d));
			float run = abs(p.x) - size.x > abs(p.y) - size.y ? p.y : p.x;
			float stitch = (1.0 - smoothstep(0.05, 0.09, abs(d + 0.22))) * step(0.45, fract(run * 1.7));
			c = mix(c, kerb_b, stitch * near);
		}
	} else if (kind == 1) {
		vec2 e = cells(vec2(UV.x, UV.y) * 0.17);
		c = mix(c, c * 1.18, step(0.55, e.y));
		float hot = 0.7 + 0.3 * sin(TIME * 1.8 + UV.y * 0.1);
		c = mix(c, mix(INK, vec3(1.0, 0.42, 0.12) * hot, step(0.5, h2(floor(vec2(UV.y / 24.0, 1.0))).x)), (1.0 - smoothstep(0.025, 0.05, e.x)) * near);
	} else if (kind == 2) {
		vec2 e = cells(vec2(UV.x * 0.09, UV.y * 0.06));
		c = mix(c, c * 1.14 + 0.03, step(0.5, e.y));
		c = mix(c, vec3(0.92, 0.97, 1.0), (1.0 - smoothstep(0.008, 0.02, e.x)) * 0.8 * near);
		float gloss = sin(UV.x * 0.55 + UV.y * 0.22 - dot(VIEW, vec3(3.0, 0.0, 9.0)));
		c = mix(c, vec3(0.95, 0.98, 1.0), smoothstep(0.93, 0.95, gloss) * 0.35);
	} else {
		vec2 t = floor(vec2(UV.x, UV.y) / 2.75);
		c = mix(c, c * 1.22 + vec3(0.02, 0.0, 0.05), mod(t.x + t.y, 2.0));
		float r = h2(t).x;
		vec2 p = fract(vec2(UV.x, UV.y) / 2.75) - 0.5;
		float star = abs(p.x) + abs(p.y);
		vec3 lamp = 0.6 + 0.4 * cos(6.283 * (r * 3.0 + vec3(0.0, 0.33, 0.67)));
		c = mix(c, lamp * 1.7, (1.0 - smoothstep(0.10, 0.13, star)) * step(0.80, r) * (0.35 + 0.65 * step(0.0, sin(TIME * 3.0 + r * 60.0))) * near);
	}
	// hand-drawn wobbly centre dashes
	float wob = sin(UV.y * 0.9) * 0.07;
	float dash = smoothstep(0.02, 0.06, 0.62 - fract(UV.y / 9.0)) * smoothstep(0.0, 0.03, fract(UV.y / 9.0));
	dash *= 1.0 - bridge;
	c = mix(c, vec3(1.0, 0.96, 0.86), dash * (1.0 - smoothstep(0.20, 0.20 + aa, abs(UV.x + wob))));
	// kerbs
	float k = half_width - 1.5;
	float stripe = smoothstep(-0.05, 0.05, sin(UV.y * 0.785));
	c = mix(c, mix(kerb_a, kerb_b, stripe), smoothstep(k, k + aa, x));
	c = mix(c, INK, 1.0 - smoothstep(0.13, 0.13 + aa, abs(x - k)));
	c = mix(c, INK, smoothstep(half_width - 0.28, half_width - 0.28 + aa, x));
	if (kind == 3) {
		// running lights along the kerb
		vec2 l = vec2(x - half_width + 0.85, (fract(UV.y / 4.0) - 0.5) * 4.0);
		float on = step(0.5, fract(floor(UV.y / 4.0) * 0.25 - TIME * 1.6));
		c = mix(c, mix(vec3(0.5, 0.4, 0.3), vec3(1.8, 1.7, 1.0), on), 1.0 - smoothstep(0.32, 0.38, length(l)));
	}
	// start line
	if (UV.y < 6.0 && x < k) {
		vec2 q = floor(vec2(UV.x, UV.y) / 1.5);
		c = mod(q.x + q.y, 2.0) < 0.5 ? vec3(1.0, 0.97, 0.9) : INK;
	}
	// cloud shadows slide over the land
	float cs = sin(wp.x * 0.017 + TIME * 0.13 + sin(wp.z * 0.012 + TIME * 0.03) * 1.6) * sin(wp.z * 0.021 - TIME * 0.05 + sin(wp.x * 0.016) * 1.3);
	c = mix(c, c * vec3(0.76, 0.74, 0.9), smoothstep(0.36, 0.42, cs) * cloud_shade);
	c = mix(c, fog, smoothstep(230.0, 620.0, length(VERTEX)) * 0.85);
	ALBEDO = c; ROUGHNESS = 1.0; SPECULAR = 0.0;
}
void light() {
	float lit = smoothstep(0.1, 0.6, ATTENUATION);
	DIFFUSE_LIGHT += mix(vec3(0.62, 0.52, 0.82), vec3(1.0), lit) * LIGHT_COLOR / PI;
}
