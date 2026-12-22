// One flat colour with the crew's two-tone light.
shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
uniform vec3 color : source_color;
void fragment() { ALBEDO = color; ROUGHNESS = 1.0; SPECULAR = 0.0; }
void light() {
	float lit = smoothstep(-0.12, 0.28, dot(NORMAL, LIGHT)) * smoothstep(0.1, 0.6, ATTENUATION);
	DIFFUSE_LIGHT += mix(vec3(0.62, 0.52, 0.82), vec3(1.0), lit) * LIGHT_COLOR / PI;
}
