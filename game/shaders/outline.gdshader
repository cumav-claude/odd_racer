// Ink line: the same mesh, a little fatter, seen from the inside.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform float width = 0.2;
void vertex() { VERTEX += NORMAL * width; }
void fragment() { ALBEDO = vec3(0.045, 0.03, 0.07); }
