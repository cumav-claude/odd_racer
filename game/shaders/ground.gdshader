// Landscape: two flat greens (or sands, or snows) in wobbly patches, same light as the toon shader.
shader_type spatial;
render_mode ambient_light_disabled;
uniform vec3 col_a : source_color;
uniform vec3 col_b : source_color;
uniform vec3 fog : source_color;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = sin(wp.x * 0.045 + sin(wp.z * 0.06) * 1.7) + sin(wp.z * 0.052 + sin(wp.x * 0.037) * 2.0);
	float n2 = sin(wp.x * 0.21 + sin(wp.z * 0.17) * 2.0) * sin(wp.z * 0.19);
	vec3 c = mix(col_a, col_b, smoothstep(-0.03, 0.03, n + n2 * 0.35));
	c = mix(c, c * 1.09, smoothstep(0.93, 0.95, n2));
	c = mix(c, fog, smoothstep(230.0, 620.0, length(VERTEX)) * 0.85);
	ALBEDO = c; ROUGHNESS = 1.0; SPECULAR = 0.0;
}
void light() {
	float lit = smoothstep(-0.12, 0.28, dot(NORMAL, LIGHT)) * smoothstep(0.1, 0.6, ATTENUATION);
	DIFFUSE_LIGHT += mix(vec3(0.62, 0.52, 0.82), vec3(1.0), lit) * LIGHT_COLOR / PI;
}
