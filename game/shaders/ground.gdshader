// Landscape: wobbly patches of two flat colours, striped rock where it is steep. Same light as the toon shader.
shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
uniform vec3 col_a : source_color;
uniform vec3 col_b : source_color;
uniform vec3 rock_a : source_color = vec3(0.55, 0.4, 0.7);
uniform vec3 rock_b : source_color = vec3(0.45, 0.32, 0.62);
uniform float cloud_shade = 0.0;
uniform vec3 fog : source_color;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment() {
	float n = sin(wp.x * 0.045 + sin(wp.z * 0.06) * 1.7) + sin(wp.z * 0.052 + sin(wp.x * 0.037) * 2.0);
	float n2 = sin(wp.x * 0.21 + sin(wp.z * 0.17) * 2.0) * sin(wp.z * 0.19);
	vec3 c = mix(col_a, col_b, smoothstep(-0.03, 0.03, n + n2 * 0.35));
	c = mix(c, c * 1.09, smoothstep(0.93, 0.95, n2));
	float layer = sin(wp.y * 1.15 + sin(wp.x * 0.13) * 0.9 + sin(wp.z * 0.11) * 0.9);
	vec3 rock = mix(rock_a, rock_b, smoothstep(-0.06, 0.06, layer));
	rock = mix(rock, rock * 0.55, smoothstep(0.985, 0.995, layer));
	float steep = normalize(wn).y;
	c = mix(rock, c, smoothstep(0.73, 0.76, steep + n2 * 0.03));
	c = mix(c, vec3(0.1, 0.06, 0.16), (1.0 - smoothstep(0.0, 0.012, abs(steep + n2 * 0.03 - 0.745))) * 0.6);
	// cloud shadows slide over the land
	float cs = sin(wp.x * 0.017 + TIME * 0.13 + sin(wp.z * 0.012 + TIME * 0.03) * 1.6) * sin(wp.z * 0.021 - TIME * 0.05 + sin(wp.x * 0.016) * 1.3);
	c = mix(c, c * vec3(0.76, 0.74, 0.9), smoothstep(0.36, 0.42, cs) * cloud_shade);
	c = mix(c, fog, smoothstep(230.0, 620.0, length(VERTEX)) * 0.85);
	ALBEDO = c; ROUGHNESS = 1.0; SPECULAR = 0.0;
}
void light() {
	float lit = smoothstep(-0.12, 0.28, dot(NORMAL, LIGHT)) * smoothstep(0.1, 0.6, ATTENUATION);
	DIFFUSE_LIGHT += mix(vec3(0.62, 0.52, 0.82), vec3(1.0), lit) * LIGHT_COLOR / PI;
}
