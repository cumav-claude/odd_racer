// A soft round light that always faces the camera.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color;
uniform float wander = 0.0; // fireflies
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	if (wander > 0.0) {
		vec3 r = INSTANCE_CUSTOM.xyz * 20.0;
		float t = TIME * 0.7;
		VERTEX *= 0.4 + 0.6 * abs(sin(t * 1.9 + r.x));
		VERTEX += vec3(sin(t + r.x), sin(t * 1.3 + r.y) * 0.6, 0.0) * wander;
	}
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = color * pow(max(0.0, 1.0 - d), 2.2) * 0.75;
}
