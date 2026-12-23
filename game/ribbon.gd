class_name Ribbon
extends MeshInstance3D
## Two streaks of colour that follow the rear wheels while drifting or boosting.

const POINTS := 16

var _left: PackedVector3Array = []
var _right: PackedVector3Array = []
var _strength: PackedFloat32Array = []
var _im := ImmediateMesh.new()
var _mat := ShaderMaterial.new()

func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _im
	_mat.shader = preload("res://game/shaders/ribbon.gdshader")
	material_override = _mat
	extra_cull_margin = 40.0

func push(l: Vector3, r: Vector3, color: Color, strength: float) -> void:
	global_transform = Transform3D.IDENTITY
	_left.append(l)
	_right.append(r)
	_strength.append(strength)
	if _left.size() > POINTS:
		_left.remove_at(0)
		_right.remove_at(0)
		_strength.remove_at(0)
	if strength > 0.0:
		_mat.set_shader_parameter("color", color)
	_im.clear_surfaces()
	var any := false
	for s in _strength:
		any = any or s > 0.0
	if not any or _left.size() < 3:
		return
	var n := _left.size()
	for which in 2:
		var side := _left if which == 0 else _right
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in n:
			var u := float(i) / (n - 1)
			var out := (_left[i] - _right[i]).normalized() * (0.85 if which == 0 else -0.85) * u * _strength[i]
			var tall := 0.55 * u * _strength[i]
			_im.surface_set_uv(Vector2(u, 0))
			_im.surface_add_vertex(side[i] - out * 0.35 + Vector3.UP * 0.14)
			_im.surface_set_uv(Vector2(u, 1))
			_im.surface_add_vertex(side[i] + out + Vector3.UP * (0.15 + tall))
		_im.surface_end()

func clear() -> void:
	_left.clear()
	_right.clear()
	_strength.clear()
	_im.clear_surfaces()
