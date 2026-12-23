class_name Wildlife
extends Node3D
## Flocks that sit beside the road and take off when a kart comes, and butterflies (or fireflies at night).

const PER_FLOCK := 9

var track: Track
var _flocks: Array[Dictionary] = []

static func make(t: Track) -> Wildlife:
	var w := Wildlife.new()
	w.track = t
	return w

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_make_flocks(rng)
	_make_flutter(rng)

func _bird_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# uv.x = how far out on the wing, uv.y = part: 0 body, 0.5 wing, 1 beak
	var tri := func(a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
		for v: Array in [[a, ua], [b, ub], [c, uc]]:
			st.set_uv(v[1])
			st.add_vertex(v[0])
	var nose := Vector3(0, 0.75, 0.75)
	var tail := Vector3(0, 0.45, -0.95)
	for x: float in [-0.3, 0.3]:
		tri.call(nose, Vector3(x, 0.5, 0), Vector3(0, 0.95, 0), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
		tri.call(tail, Vector3(x, 0.5, 0), Vector3(0, 0.95, 0), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
		tri.call(nose, Vector3(x, 0.5, 0), Vector3(0, 0.15, 0), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
		tri.call(tail, Vector3(x, 0.5, 0), Vector3(0, 0.15, 0), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
		var tip := Vector3(signf(x) * 1.5, 0.7, -0.35)
		tri.call(Vector3(x * 0.5, 0.7, 0.4), Vector3(x * 0.5, 0.7, -0.45), tip, Vector2(0, 0.5), Vector2(0, 0.5), Vector2(1, 0.5))
	tri.call(nose + Vector3(-0.1, 0.05, -0.05), nose + Vector3(0.1, 0.05, -0.05), nose + Vector3(0, -0.05, 0.4), Vector2(0, 1), Vector2(0, 1), Vector2(0, 1))
	return st.commit()

func _batch(mesh: Mesh, count: int, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.custom_aabb = AABB(Vector3(-900, -60, -900), Vector3(1800, 300, 1800))
	add_child(n)
	return mm

func _make_flocks(rng: RandomNumberGenerator) -> void:
	var at := 190.0
	while at < track.length - 90.0:
		if not track.flag(track.in_cave, at) and not track.flag(track.on_bridge, at):
			_flocks.append({"s": at, "side": 1.0 if rng.randf() < 0.5 else -1.0, "up": -1.0, "birds": []})
		at += 175.0
	var mm := _batch(_bird_mesh(), _flocks.size() * PER_FLOCK, track._mat("bird", {"color": track.kerb_a, "tip": Color("fff6df")}))
	for f in _flocks.size():
		var fl := _flocks[f]
		fl.mm = mm
		for i in PER_FLOCK:
			var lat: float = fl.side * (track.half_width + rng.randf_range(2.0, 7.0))
			var s: float = fl.s + rng.randf_range(-9, 9)
			var p := track.point(s, lat)
			p.y = track.height_at(p.x, p.z)
			fl.birds.append({"home": p, "yaw": rng.randf() * TAU, "id": f * PER_FLOCK + i, "size": rng.randf_range(1.3, 1.9), "wait": rng.randf() * 0.35,
				"away": (track.right_at(s) * fl.side * rng.randf_range(4, 14) + track.forward_at(s) * rng.randf_range(12, 26) + Vector3.UP * rng.randf_range(9, 15))})
		_draw_flock(fl)

func _draw_flock(fl: Dictionary) -> void:
	for b: Dictionary in fl.birds:
		var t := maxf(0.0, fl.up - b.wait) if fl.up >= 0.0 else 0.0
		var p: Vector3 = b.home + b.away * t * (0.4 + minf(t, 1.0) * 0.6)
		var yaw: float = b.yaw if t <= 0.0 else atan2(b.away.x, b.away.z)
		var size: float = b.size * clampf(6.0 - t, 0.0, 1.0)
		fl.mm.set_instance_transform(b.id, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * maxf(size, 0.001)), p))
		fl.mm.set_instance_custom_data(b.id, Color(b.wait * 3.0, 1.0 if t > 0.0 else 0.0, 0, 0))

## Called by the race.
func tick(dt: float, racers: Array[Racer]) -> void:
	for fl in _flocks:
		if fl.up < 0.0:
			for r in racers:
				var ds := wrapf(fl.s - r.s, -track.length / 2, track.length / 2)
				if ds > -5.0 and ds < 34.0 and r.vel.length() > 12.0:
					fl.up = 0.0
					Sfx.at("flutter", fl.birds[0].home, 0.5)
					break
		else:
			fl.up += dt
			if fl.up < 6.6:
				_draw_flock(fl)
			elif fl.up > 16.0:
				fl.up = -1.0
				_draw_flock(fl)

func _make_flutter(rng: RandomNumberGenerator) -> void:
	var night := track.stars > 0.0
	var count := 150 if night else (120 if track.weather == "petals" else 0)
	if Game.lite:
		count /= 2
	if count == 0:
		return
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.5) if night else Vector2(1.1, 0.9)
	q.subdivide_width = 1
	var mm := _batch(q, count, track._mat("halo", {"color": Color("d6ff7a"), "wander": 2.2}) if night else track._mat("butterfly", {}))
	for i in count:
		var s := rng.randf() * track.length
		if track.flag(track.in_cave, s):
			s = fposmod(s + 300.0, track.length)
		var p := track.point(s, (track.half_width + rng.randf_range(-3, 14)) * (1.0 if rng.randf() < 0.5 else -1.0))
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3.UP * rng.randf_range(1.6, 4.5)))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), 0))
