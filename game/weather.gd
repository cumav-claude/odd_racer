class_name Weather
extends CPUParticles3D
## Something in the air, always around the camera: petals, embers, snow or confetti.

const KINDS := {
	"petals": {"amount": 150, "size": 0.5, "colors": ["ffb3d1", "ffffff", "ffd9e8", "fff0a8"], "dir": Vector3(1, -0.35, 0.3), "speed": 3.0, "fall": -0.5, "shape": "petal"},
	"embers": {"amount": 170, "size": 0.27, "colors": ["ffd54a", "ff8a2b", "ff5a2b"], "dir": Vector3(0.3, 1, 0), "speed": 3.5, "fall": 1.0, "shape": "dot"},
	"snow": {"amount": 380, "size": 0.27, "colors": ["ffffff", "e6f3ff"], "dir": Vector3(0.5, -1, 0.2), "speed": 5.0, "fall": -0.6, "shape": "dot"},
	"confetti": {"amount": 160, "size": 0.38, "colors": ["ff4fd0", "6ff4ff", "ffcf4d", "7dff9a", "ff6a5a"], "dir": Vector3(0.4, -1, 0), "speed": 2.4, "fall": -0.5, "shape": "square"},
}

var _last := Vector3.ZERO

static func make(kind: String) -> Weather:
	var w := Weather.new()
	var k: Dictionary = KINDS[kind]
	var img := Image.create(32, 32, true, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var p := Vector2(x - 15.5, y - 15.5) / 15.0
			var d := p.length()
			if k.shape == "petal":
				d = Vector2(p.x * 1.9, p.y).length() + maxf(0.0, p.y) * 0.25
			elif k.shape == "square":
				d = maxf(absf(p.x), absf(p.y) * 1.6)
			img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * 6.0, 0.0, 1.0)))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	if kind == "embers":
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var q := QuadMesh.new()
	q.size = Vector2.ONE * k.size
	q.material = m
	w.mesh = q
	w.amount = int(k.amount * (0.4 if Game.lite else 1.0))
	w.lifetime = 1.9
	w.preprocess = 1.9
	w.emission_shape = EMISSION_SHAPE_BOX
	w.emission_box_extents = Vector3(28, 11, 28)
	w.direction = k.dir
	w.spread = 25.0
	w.initial_velocity_min = k.speed * 0.6
	w.initial_velocity_max = k.speed * 1.4
	w.gravity = Vector3(0, k.fall, 0)
	w.angle_max = 360.0
	w.angular_velocity_min = -160.0
	w.angular_velocity_max = 160.0
	w.scale_amount_min = 0.6
	w.scale_amount_max = 1.5
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var cs: Array = k.colors
	g.offsets = range(cs.size()).map(func(i: int) -> float: return float(i) / cs.size())
	g.colors = cs.map(func(c: String) -> Color: return Color(c))
	w.color_initial_ramp = g
	var pop := Curve.new()
	for pt: Vector2 in [Vector2(0, 0), Vector2(0.15, 1), Vector2(0.8, 1), Vector2(1, 0)]:
		pop.add_point(pt)
	w.scale_amount_curve = pop
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	w.custom_aabb = AABB(Vector3(-400, -200, -400), Vector3(800, 400, 800))
	return w

func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and dt > 0.0:
		var p := cam.global_position
		var v := ((p - _last) / dt).limit_length(70.0)
		_last = p
		global_position = p - cam.global_basis.z * 20.0 + v * 0.85 + Vector3.UP * 3.0
