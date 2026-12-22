// Soft two-tone toon light with a bright rim. The black outlines are real
// geometry inside the models, so this shader only does the paint.
// It ignores ambient light on purpose: your scene needs one DirectionalLight3D.
shader_type spatial;
render_mode cull_back, ambient_light_disabled;

uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap;
uniform vec3 shade_color : source_color = vec3(0.62, 0.52, 0.82); // tint of the shadow side
uniform float rim : hint_range(0.0, 1.0) = 0.3;
uniform float photo : hint_range(0.0, 1.0) = 0.0; // 1 = frozen in a black and white photo

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float g = dot(c, vec3(0.3, 0.55, 0.15));
	ALBEDO = mix(c, vec3(g * 1.05, g, g * 0.88), photo);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = smoothstep(-0.12, 0.28, dot(NORMAL, LIGHT)) * smoothstep(0.1, 0.6, ATTENUATION);
	float edge = smoothstep(0.62, 0.8, 1.0 - max(dot(NORMAL, VIEW), 0.0)) * rim * lit;
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += (mix(shade_color, vec3(1.0), lit) + edge) * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR / PI;
	}
}
