// Tears, lava or ice, depending on the two colours.
shader_type spatial;
render_mode unshaded;
uniform vec3 col_a : source_color;
uniform vec3 col_b : source_color;
uniform float flow = 1.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * 0.16;
	float t = TIME * flow;
	p += vec2(sin(p.y * 1.3 + t * 0.5), cos(p.x * 1.1 + t * 0.4)) * 0.7;
	float w = abs(sin(p.x + sin(p.y * 1.7 + t * 0.6)) + sin(p.y * 1.2 + sin(p.x * 0.8 - t * 0.5)));
	vec3 c = mix(col_a, col_a * 0.86, smoothstep(0.9, 0.95, sin(p.x * 0.4) * sin(p.y * 0.35) + 0.5));
	ALBEDO = mix(col_b, c, smoothstep(0.10, 0.15, w));
}
