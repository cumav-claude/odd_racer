shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float amount = 1.0;
void fragment() {
	vec2 uv = SCREEN_UV;
	float run = sin(uv.x * 34.0) * sin(uv.x * 13.0 + 1.0);
	uv += vec2(sin(uv.y * 22.0 + TIME * 4.0 + run * 3.0), cos(uv.x * 26.0 + TIME * 2.0)) * 0.007 * amount;
	vec3 c = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785;
		c += texture(screen, uv + vec2(cos(a), sin(a) * 1.7) * 0.006 * amount).rgb;
	}
	c /= 8.0;
	COLOR = vec4(mix(c, vec3(0.45, 0.75, 1.0), 0.16 * amount + 0.1 * amount * smoothstep(0.5, 0.9, run)), 1.0);
}
