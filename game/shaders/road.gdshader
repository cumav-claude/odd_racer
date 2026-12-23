// UV.x = metres right of the centre line, UV.y = metres along the lap.
shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
uniform vec3 road : source_color;
uniform vec3 kerb_a : source_color;
uniform vec3 kerb_b : source_color;
uniform vec3 fog : source_color;
uniform float half_width = 11.0;
uniform float cloud_shade = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
const vec3 INK = vec3(0.045, 0.03, 0.07);
void fragment() {
	float x = abs(UV.x);
	float aa = fwidth(UV.x) + 0.02;
	vec3 c = road;
	float speck = sin(UV.y * 1.3 + sin(UV.x * 1.9) * 2.0) * sin(UV.x * 1.7 + UV.y * 0.35);
	c = mix(c, road * 1.13, smoothstep(0.90, 0.93, speck));
	c = mix(c, road * 0.86, smoothstep(0.0, 1.0, x / half_width) * 0.5);
	// hand-drawn wobbly centre dashes
	float wob = sin(UV.y * 0.9) * 0.07;
	float dash = smoothstep(0.02, 0.06, 0.62 - fract(UV.y / 9.0)) * smoothstep(0.0, 0.03, fract(UV.y / 9.0));
	c = mix(c, vec3(1.0, 0.96, 0.86), dash * (1.0 - smoothstep(0.20, 0.20 + aa, abs(UV.x + wob))));
	// kerbs
	float k = half_width - 1.5;
	float stripe = smoothstep(-0.05, 0.05, sin(UV.y * 0.785));
	c = mix(c, mix(kerb_a, kerb_b, stripe), smoothstep(k, k + aa, x));
	c = mix(c, INK, 1.0 - smoothstep(0.13, 0.13 + aa, abs(x - k)));
	c = mix(c, INK, smoothstep(half_width - 0.28, half_width - 0.28 + aa, x));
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
