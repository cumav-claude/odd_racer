// Toon grass that leans in the wind. Without a texture it draws the ink outline.
shader_type spatial;
render_mode ambient_light_disabled;
uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap;
uniform bool ink = false;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(TIME * 1.7 + w.x * 0.09 + w.z * 0.07) * 0.6 + sin(TIME * 3.9 + w.x * 0.4) * 0.25 + 0.35;
	float h = max(VERTEX.y, 0.0);
	VERTEX.xz += vec2(0.8, 0.5) * gust * h * h * 0.28;
}
void fragment() { ALBEDO = ink ? vec3(0.045, 0.03, 0.07) : texture(tex, UV).rgb; ROUGHNESS = 1.0; SPECULAR = 0.0; }
void light() {
	float lit = smoothstep(-0.12, 0.28, dot(NORMAL, LIGHT)) * smoothstep(0.1, 0.6, ATTENUATION);
	DIFFUSE_LIGHT += (ink ? vec3(1.0) : mix(vec3(0.62, 0.52, 0.82), vec3(1.0), lit)) * LIGHT_COLOR / PI;
}
