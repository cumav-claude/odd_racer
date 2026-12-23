class_name Track
extends Node3D
## A race track. Everything is built from the child Path3D "Road" when the scene starts:
## road, kerbs, landscape, walls, pads, ramps and scenery. Edit the path in the editor to
## change the layout. Positions "along the lap" run from 0 (start line) to 1.

@export var title := "Track"
@export var tagline := ""
@export var laps := 3
@export var music := "music_meadow"
@export var half_width := 11.0
## 1 = normal, lower = icy
@export var grip := 1.0
@export_group("Colours")
@export var sky_top := Color("ff9f45")
@export var sky_low := Color("ffe07a")
@export var cloud := Color("fff3c9")
@export var ground_a := Color("7fd1a8")
@export var ground_b := Color("6cc29a")
@export var road := Color("5b4b8a")
@export var kerb_a := Color("e8394a")
@export var kerb_b := Color("fff6df")
@export var sunlight := Color.WHITE
@export var stars := 0.0
@export var far_hills := Color("6f9fe0")
## Where the rainbow stands: a direction on the ground. Zero = no rainbow.
@export var rainbow := Vector2.ZERO
## x, z = middle, y = size of a big wheel; the last number turns it.
@export var big_wheel := Vector4.ZERO
@export var ray_color := Color("fff3b8")
@export_enum("none", "petals", "embers", "snow", "confetti") var weather := "none"
## Bloom around lava, neon and boosts. 0 = off. Bright snow and clouds do not like it.
@export var glow := 0.0
@export_group("Landscape")
@export var hill_height := 10.0
@export var meadow_count := 1500
@export var forest: Array[PackedScene] = []
@export var forest_count := 120
@export var small_decor: Array[PackedScene] = []
@export var small_count := 90
@export_group("On the road")
## Rows of item balloons, along the lap.
@export var item_rows: PackedFloat32Array = []
## x = along the lap, y = metres right of the centre line.
@export var boost_pads: PackedVector2Array = []
@export var ramps: PackedVector2Array = []
@export var tunnels: PackedFloat32Array = []
@export var snail_crossings: PackedFloat32Array = []
## The volcano spits onto the road between these two places. Zero = never.
@export var lob_zone := Vector2.ZERO
## Giant gloves that punch across the road: x = along the lap, y = side they come from (-1 left, 1 right).
@export var punchers: PackedVector2Array = []
## Things that roll down the road towards you, between these two places.
@export var roll_zone := Vector2.ZERO
@export_enum("onion", "snow", "coin") var roller := "onion"
## Triangles of cones to bowl over.
@export var pins: PackedFloat32Array = []
## Golden trophies to find: x = along the lap, y = height, z = metres right.
@export var golds: PackedVector3Array = []
@export var fireworks := false
@export_group("Set pieces")
## All of these run from x to y along the lap.
@export var caves: PackedVector2Array = []
@export_enum("Sock", "Lava", "Ice", "Disco") var cave_kind := 0
@export var cave_a := Color("e8394a")
@export var cave_b := Color("fff6df")
@export var bridges: PackedVector2Array = []
@export var canyons: PackedVector2Array = []
@export var rock_a := Color("8f6fc0")
@export var rock_b := Color("7b5cae")
## x, z = middle, y = radius.
@export var lakes: PackedVector3Array = []
@export var water_a := Color("4fa8f5")
@export var water_b := Color("d8f1ff")
@export var water_flow := 1.0
## Rows of props on both sides of the road. Each one: from, to (along the lap), scenes, gap (metres),
## off (metres outside the kerb), size, sides (-1 left, 0 both, 1 right), face (turn towards the road).
@export var avenues: Array[Dictionary] = []
## Washing lines over the road.
@export var buntings: PackedFloat32Array = []
## Where the opening shots look.
@export var views := Vector2(0.33, 0.62)

const STEP := 2.0
const SHOULDER := 7.0 ## metres of rough ground between kerb and wall
const CELL := 4.0
const WATER := -3.0
const TUBE := 12.7
const RAMP_LEN := 13.5
const RAMP_W := 4.9
const RAMP_LOW := 0.15
const RAMP_H := 2.65

var length := 0.0
var count := 0
var step := STEP
var pos: PackedVector3Array = []
var tan3: PackedVector3Array = []
var rgt: PackedVector3Array = []
var curv: PackedFloat32Array = [] ## signed, + = the road bends left
var wall: PackedFloat32Array = []
var in_cave: PackedByteArray = []
var on_bridge: PackedByteArray = []
var in_canyon: PackedByteArray = []
var bales: Array[Dictionary] = []
var map_points: PackedVector2Array = []
var pads: Array[Node3D] = []
var ramp_nodes: Array[Node3D] = []
var lights: CrewProp
var sun: DirectionalLight3D
var environment: Environment
var air: Weather
var wildlife: Wildlife
var stands: Array[Node3D] = []
var _sun_node: Node3D
var _wheel: Node3D

var _grid_h: PackedFloat32Array = []
var _near_any: PackedFloat32Array = []
var _gw := 0
var _gd := 0
var _origin := Vector2.ZERO
var _noise := FastNoiseLite.new()

func _ready() -> void:
	if Game.lite:
		forest_count = int(forest_count * 0.4)
		small_count = int(small_count * 0.35)
		meadow_count = int(meadow_count * 0.35)
		glow = 0.0
	_sample()
	_make_sky()
	_make_terrain()
	_make_road()
	_make_set_pieces()
	_make_props()
	_make_avenues()
	_make_tear_falls()
	if big_wheel != Vector4.ZERO:
		_make_big_wheel()
	for n: Node3D in $Landmarks.get_children():
		if not n.name.begins_with("SleepySun"):
			n.position.y += maxf(height_at(n.position.x, n.position.z), WATER if _in_lake(n.position) else -99.0)
	if stars > 0.0:
		_make_halos()
	_make_verge()
	wildlife = Wildlife.make(self)
	add_child(wildlife)
	_make_scenery()

# --- the line -----------------------------------------------------------------------------

func _sample() -> void:
	var c: Curve3D = ($Road as Path3D).curve
	length = c.get_baked_length()
	count = int(round(length / STEP))
	step = length / count
	for i in count:
		pos.append(c.sample_baked(i * step, true))
	for i in count:
		var t := (pos[(i + 1) % count] - pos[(i - 1 + count) % count]).normalized()
		tan3.append(t)
		rgt.append(Vector3(-t.z, 0, t.x).normalized())
		map_points.append(Vector2(pos[i].x, pos[i].z))
	for i in count:
		var a := tan3[(i - 3 + count) % count]
		var b := tan3[(i + 3) % count]
		curv.append(angle_difference(atan2(a.x, a.z), atan2(b.x, b.z)) / (6.0 * step))
		wall.append(half_width + SHOULDER)
	in_cave = _marks(caves)
	on_bridge = _marks(bridges)
	in_canyon = _marks(canyons)
	for i in count:
		if on_bridge[i] or in_cave[i]:
			wall[i] = half_width - 0.6
	_bank()
	for t in tunnels:
		var mid := int(t * count)
		for k in range(-22, 23):
			var i := (mid + k + count) % count
			var squeeze := clampf((22 - absi(k)) / 10.0, 0.0, 1.0)
			wall[i] = minf(wall[i], lerpf(half_width + SHOULDER, half_width - 0.6, squeeze))

func _marks(ranges: PackedVector2Array) -> PackedByteArray:
	var m: PackedByteArray = []
	m.resize(count)
	for q in ranges:
		for i in range(int(q.x * count), int(q.y * count) + 1):
			m[i % count] = 1
	return m

## Corners lean inwards. The y of "rgt" is how much the road rises per metre to the right.
func _bank() -> void:
	var want: PackedFloat32Array = []
	for i in count:
		var flat := in_cave[i] or i < 25 or i > count - 40
		for t in ramps:
			flat = flat or absf(wrapf(i * step - t.x * length, -length / 2, length / 2)) < 24.0
		want.append(0.0 if flat else clampf(curv[i] * 7.5, -0.2, 0.2))
	for i in count:
		var sum := 0.0
		for k in range(-9, 10):
			sum += want[posmod(i + k, count)]
		rgt[i].y = sum / 19.0
	# walls close in gently before a bridge or cave
	var hard := wall.duplicate()
	for i in count:
		for k in range(-8, 9):
			var w := hard[posmod(i + k, count)]
			if w < half_width:
				wall[i] = minf(wall[i], w + absi(k) * 1.0)

func point(s: float, lat := 0.0) -> Vector3:
	s = fposmod(s, length)
	var i := int(s / step) % count
	var f := s / step - floorf(s / step)
	var j := (i + 1) % count
	return pos[i].lerp(pos[j], f) + rgt[i].lerp(rgt[j], f) * lat

func right_at(s: float) -> Vector3:
	return rgt[int(fposmod(s, length) / step) % count]

func forward_at(s: float) -> Vector3:
	var i := int(fposmod(s, length) / step) % count
	var t := tan3[i]
	return Vector3(t.x, 0, t.z).normalized()

func flag(marks: PackedByteArray, s: float) -> bool:
	return marks[int(fposmod(s, length) / step) % count] == 1

func curve_at(s: float) -> float:
	return curv[int(fposmod(s, length) / step) % count]

func slope_at(s: float) -> float:
	return tan3[int(fposmod(s, length) / step) % count].y

func wall_at(s: float) -> float:
	return wall[int(fposmod(s, length) / step) % count]

## Where a point is on the lap: x = metres from the start line, y = metres right of the centre.
## "near" is the last known distance; pass -1 to search the whole lap.
func locate(p: Vector3, near := -1.0) -> Vector2:
	var best := 0
	var bd := INF
	var from := 0
	var to := count
	if near >= 0.0:
		var m := int(near / step)
		from = m - 14
		to = m + 15
	for k in range(from, to):
		var i := posmod(k, count)
		var d := Vector2(p.x - pos[i].x, p.z - pos[i].z).length_squared()
		if d < bd:
			bd = d
			best = i
	var off := p - pos[best]
	var fw := Vector3(tan3[best].x, 0, tan3[best].z).normalized()
	var s := best * step + clampf(off.dot(fw), -step, step)
	var q := p - point(s)
	var rr := right_at(s)
	return Vector2(fposmod(s, length), q.x * rr.x + q.z * rr.z)

## Height a kart drives on, ramps included.
func surface(s: float, lat: float) -> float:
	var y := point(s).y - 0.3 * smoothstep(half_width - 0.2, half_width + 0.8, absf(lat))
	for r in ramps:
		var ds := wrapf(s - r.x * length, -length * 0.5, length * 0.5)
		if ds >= 0.0 and ds <= RAMP_LEN and absf(lat - r.y) < RAMP_W:
			y += lerpf(RAMP_LOW, RAMP_H, ds / RAMP_LEN)
	return y

## Just past the lip of a ramp?
func off_ramp(s: float, lat: float) -> bool:
	for r in ramps:
		var ds := wrapf(s - r.x * length, -length * 0.5, length * 0.5)
		if ds >= RAMP_LEN - 0.5 and ds < RAMP_LEN + 3.0 and absf(lat - r.y) < RAMP_W + 0.5:
			return true
	return false

func on_pad(s: float, lat: float) -> bool:
	for p in boost_pads:
		if absf(wrapf(s - p.x * length, -length * 0.5, length * 0.5)) < 4.0 and absf(lat - p.y) < 3.4:
			return true
	return false

## The nearest tongue slurps, the nearest ramp wobbles.
func react(list: Array[Node3D], where: Vector3, clip: String) -> void:
	for n in list:
		if n.position.distance_to(where) < 14.0 and not n.anim.current_animation == clip:
			await n.play(clip)
			n.rest()

# --- landscape ----------------------------------------------------------------------------

func height_at(x: float, z: float) -> float:
	var u := clampf((x - _origin.x) / CELL, 0, _gw - 1.001)
	var v := clampf((z - _origin.y) / CELL, 0, _gd - 1.001)
	var i := int(u)
	var j := int(v)
	var a := lerpf(_grid_h[j * _gw + i], _grid_h[j * _gw + i + 1], u - i)
	var b := lerpf(_grid_h[(j + 1) * _gw + i], _grid_h[(j + 1) * _gw + i + 1], u - i)
	return lerpf(a, b, v - j)

func _make_terrain() -> void:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in map_points:
		lo = lo.min(p)
		hi = hi.max(p)
	const EDGE := 170.0
	const REACH := 65.0
	_origin = lo - Vector2.ONE * EDGE
	_gw = int((hi.x - lo.x + EDGE * 2) / CELL) + 1
	_gd = int((hi.y - lo.y + EDGE * 2) / CELL) + 1
	var n := _gw * _gd
	var near: PackedFloat32Array = []
	near.resize(n)
	near.fill(REACH)
	_near_any = near.duplicate()
	var who: PackedInt32Array = []
	who.resize(n)
	who.fill(-1)
	var wsum: PackedFloat32Array = []
	wsum.resize(n)
	var hsum: PackedFloat32Array = []
	hsum.resize(n)
	var lid: PackedFloat32Array = [] ## land must stay below a bridge
	lid.resize(n)
	lid.fill(INF)
	# every bit of road presses its height into the ground around it
	for k in range(0, count, 3):
		var p := pos[k]
		var q := rgt[k]
		var bridge := on_bridge[k] == 1
		var r := int((34.0 if bridge else REACH) / CELL)
		var ci := int((p.x - _origin.x) / CELL)
		var cj := int((p.z - _origin.y) / CELL)
		for j in range(cj - r, cj + r + 1):
			var dz := _origin.y + j * CELL - p.z
			for i in range(ci - r, ci + r + 1):
				var dx := _origin.x + i * CELL - p.x
				var d2 := dx * dx + dz * dz
				if d2 > REACH * REACH:
					continue
				var id := j * _gw + i
				var d := sqrt(d2)
				if d < _near_any[id]:
					_near_any[id] = d
				if bridge:
					var across := dx * q.x + dz * q.z
					if absf(dx * tan3[k].x + dz * tan3[k].z) < 7.0 and absf(across) < half_width + 6.0:
						lid[id] = minf(lid[id], p.y + across * q.y - 1.2)
					continue
				var w := 1.0 / (d2 * d2 * d2 + 1.0)
				wsum[id] += w
				hsum[id] += w * (p.y + clampf(dx * q.x + dz * q.z, -20.0, 20.0) * q.y)
				if d < near[id]:
					near[id] = d
					who[id] = k
	_noise.seed = title.hash()
	_noise.frequency = 0.009
	_grid_h.resize(n)
	var roof: PackedByteArray = []
	roof.resize(n)
	var verts: PackedVector3Array = []
	verts.resize(n)
	for j in _gd:
		for i in _gw:
			var id := j * _gw + i
			var x := _origin.x + i * CELL
			var z := _origin.y + j * CELL
			var base := hsum[id] / wsum[id] if wsum[id] > 0.0 else 0.0
			var d := near[id]
			var bumpy := _noise.get_noise_2d(x * 4.0, z * 4.0)
			var hills := maxf((_noise.get_noise_2d(x, z) * 0.9 + 0.35) * hill_height, -1.0)
			var rim := minf(minf(i, _gw - 1 - i), minf(j, _gd - 1 - j)) * CELL
			hills += (1.0 - smoothstep(0.0, 110.0, rim)) * hill_height * 1.6
			for l in lakes:
				var shore := Vector2(x - l.x, z - l.z).length() + bumpy * 9.0
				hills = lerpf(-9.0, hills, smoothstep(l.y - 10.0, l.y + 10.0, shore))
			var edge := half_width + SHOULDER + 2.0
			var h := lerpf(base - 0.35, hills, smoothstep(edge, REACH, d))
			var k := who[id]
			if k >= 0 and in_cave[k]:
				# a mountain on top of the tunnel
				h = maxf(hills, lerpf(base + 21.0 + bumpy * 5.0, hills, smoothstep(24.0, REACH, d)))
				roof[id] = 1
			elif k >= 0 and in_canyon[k]:
				h = maxf(h, lerpf(base - 0.35, base + 21.0 + bumpy * 13.0, smoothstep(edge - 1.0, edge + 8.0, d)) * (1.0 - smoothstep(38.0, REACH, d)))
			h = minf(h, lid[id])
			_grid_h[id] = h
			verts[id] = Vector3(x, h, z)
	var norms: PackedVector3Array = []
	norms.resize(n)
	var idx: PackedInt32Array = []
	for j in _gd:
		for i in _gw:
			var id := j * _gw + i
			var l := _grid_h[j * _gw + maxi(i - 1, 0)]
			var rr := _grid_h[j * _gw + mini(i + 1, _gw - 1)]
			var u := _grid_h[maxi(j - 1, 0) * _gw + i]
			var d := _grid_h[mini(j + 1, _gd - 1) * _gw + i]
			norms[id] = Vector3(l - rr, CELL * 2, u - d).normalized()
			if i < _gw - 1 and j < _gd - 1:
				# leave a hole where a road drives into a mountain; the gate covers its edge
				var mix := roof[id] + roof[id + 1] + roof[id + _gw] + roof[id + _gw + 1]
				if mix > 0 and mix < 4 and near[id] < 17.0:
					continue
				idx.append_array([id, id + 1, id + _gw, id + 1, id + _gw + 1, id + _gw])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = mesh
	ground.material_override = _mat("ground", {"col_a": ground_a, "col_b": ground_b, "rock_a": rock_a, "rock_b": rock_b, "fog": sky_low, "cloud_shade": 0.0 if stars > 0.0 else 1.0})
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	# CrewScatter and CrewMeadow look for the ground with a ray, so it needs a collider
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)
	# the land beyond the edge
	var far := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 3000
	far.mesh = plane
	far.position = Vector3((lo.x + hi.x) / 2, -10.0, (lo.y + hi.y) / 2)
	far.material_override = ground.material_override
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(far)

func _mat(shader: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://game/shaders/%s.gdshader" % shader)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m

## The beams stay behind the sun wherever you are.
func _process(dt: float) -> void:
	if _wheel:
		_wheel.rotation.z += dt * 0.16
		for g: Node3D in _wheel.get_children():
			if g.name.begins_with("Cabin"):
				g.rotation.z = -_wheel.rotation.z
	var cam := get_viewport().get_camera_3d()
	if cam and _sun_node:
		(environment.sky.sky_material as ShaderMaterial).set_shader_parameter("sun_dir", (_sun_node.global_position - cam.global_position).normalized())

func _sun_dir() -> Vector3:
	for n: Node3D in $Landmarks.get_children():
		if n.name.begins_with("SleepySun"):
			_sun_node = n
			var mid := pos[0].lerp(pos[count / 2], 0.5)
			return (n.position - mid).normalized()
	return Vector3.ZERO

## Soft light around lamps, drawn as one batch.
func _make_halos() -> void:
	var spots: PackedVector3Array = []
	for n in get_children():
		if n is CrewDecor and String(n.scene_file_path).contains("eye_lamp"):
			spots.append(n.position + Vector3.UP * 5.6 * n.scale.y)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(9, 9)
	mm.mesh = q
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, Transform3D(Basis(), spots[i]))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = _mat("halo", {"color": Color("ffd98a")})
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func _make_sky() -> void:
	var sky := Sky.new()
	sky.sky_material = _mat("sky", {"top": sky_top, "low": sky_low, "cloud": cloud, "stars": stars, "layers": 2 if Game.lite else 3, "sun_dir": _sun_dir(), "ray_color": ray_color, "far_hills": far_hills, "hill_kind": cave_kind, "rainbow": rainbow.normalized()})
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	if glow > 0.0:
		env.glow_enabled = true
		env.glow_intensity = glow
		env.glow_strength = 1.1
		env.glow_bloom = 0.0
		env.glow_hdr_threshold = 0.82
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	environment = env
	if weather != "none":
		air = Weather.make(weather)
		add_child(air)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 38, 0)
	sun.light_color = sunlight
	sun.shadow_enabled = not Game.lite
	sun.shadow_opacity = 0.75
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 110.0
	add_child(sun)

# --- road ---------------------------------------------------------------------------------

func _make_road() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count + 1:
		var k := i % count
		for lat: float in [-half_width, 0.0, half_width]:
			st.set_normal(Vector3.UP)
			st.set_color(Color(float(on_bridge[k]), 0, 0))
			st.set_uv(Vector2(lat, i * step))
			st.add_vertex(pos[k] + rgt[k] * lat)
	for i in count:
		for q in 2:
			var a := i * 3 + q
			for v in [a, a + 3, a + 1, a + 1, a + 3, a + 4]:
				st.add_index(v)
	var m := MeshInstance3D.new()
	m.name = "RoadMesh"
	m.mesh = st.commit()
	m.material_override = _mat("road", {"road": road, "kerb_a": kerb_a, "kerb_b": kerb_b, "fog": sky_low, "half_width": half_width, "kind": cave_kind, "cloud_shade": 0.0 if stars > 0.0 else 1.0})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

func _drop(path: String, s: float, lat: float, yaw_off := 0.0, sc := 1.0, up := 0.0) -> Node3D:
	var n: Node3D = load("res://%s.tscn" % path).instantiate()
	if n is CrewDecor:
		n.draw_distance = 260.0
	var f := forward_at(s)
	n.position = point(s, lat) + Vector3.UP * up
	n.rotation.y = atan2(f.x, f.z) + yaw_off
	n.scale = Vector3.ONE * sc
	add_child(n)
	if path.contains("grandstand"):
		stands.append(n)
		# lots of tiny people: no need for their shadows
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 170.0
	return n

func _make_props() -> void:
	for p in boost_pads:
		var pad := _drop("crew_items/track/tongue_boost_pad", p.x * length, p.y, 0, 1.0, 0.04)
		pad.rotation.x = -atan((point(p.x * length + 4.0).y - point(p.x * length - 4.0).y) / 8.0)
		pads.append(pad)
	for r in ramps:
		var mid := r.x * length + RAMP_LEN / 2
		var flop := _drop("crew_items/track/flipflop_ramp", mid, r.y, 0, 1.0, -0.45)
		flop.scale = Vector3(1.5, 1.25, 1.1)
		ramp_nodes.append(flop)
	for t in tunnels:
		# the box face looks along +Z, so turn it towards the karts
		_drop("crew_decor/landmarks/shoebox_tunnel", t * length, 0, PI, 1.12, -0.1).set("draw_distance", 0.0)
	_drop("crew_items/track/start_arch", 3, 0, PI, 1.45, 0.1)
	lights = _drop("crew_items/track/start_lights", 9, -half_width - 2.5, PI - 0.25, 1.5, -0.3)
	_drop("crew_items/track/finish_flag", 3, half_width + 5.5, PI, 1.6, -0.3)
	_drop("crew_decor/trackside/sock_bunting", 60, 0, PI, 3.0, -0.4)
	var out := half_width + SHOULDER + 5.0
	for k in range(0, 11, 2 if Game.lite else 1):
		for sd: float in [-1.0, 1.0]:
			_drop("crew_decor/trackside/grandstand" + ("_blue" if (k + int(sd)) % 2 == 0 else ""), 100.0 - k * 13.0 - (0.0 if k < 7 else 6.0), sd * out, sd * PI / 2, 1.15, -0.4)
	_drop("crew_decor/trackside/loud_speaker", 6, -out + 2, PI, 1.2, -0.4)
	_drop("crew_decor/trackside/loud_speaker", 6, out - 2, PI, 1.2, -0.4)
	_drop("crew_decor/trackside/tube_man", -52, -out + 3, PI, 1.4, -0.4)
	_drop("crew_decor/trackside/tube_man_blue", -52, out - 3, PI, 1.4, -0.4)
	_drop("crew_decor/trackside/balloon_bunch", 12, -out + 3, 0, 1.2, -0.4)
	for b in buntings:
		_drop("crew_decor/trackside/sock_bunting", b * length, 0, PI, 3.0, -0.4)
	# walls: ropes on straights, pillows in corners
	var used := -99.0
	var boards := ["crew_decor/trackside/billboard_wow", "crew_decor/trackside/billboard_peel_out", "crew_decor/trackside/billboard_cry_more"]
	var board_i := 0
	var last_paint := -99.0
	var last_board := 0.0
	var s := 22.0
	while s < length - 22.0:
		if flag(on_bridge, s) or flag(in_cave, s) or wall_at(s) < half_width + SHOULDER - 0.5:
			s += 4.0
			continue
		var c := curve_at(s)
		var sharp := absf(c)
		var side := signf(c) # bend left (+): the outside is on the right (+)
		var edge := wall_at(s) + 1.6
		if sharp > 1.0 / 75.0 and s - last_paint > 50.0 and s > 60.0:
			_paint_arrows(s - 34.0, side)
		if sharp > 1.0 / 75.0:
			last_paint = s
		var in_tunnel := wall_at(s) < half_width + SHOULDER - 0.5
		if in_tunnel:
			s += 6.0
			continue
		if sharp > 1.0 / 75.0:
			var b := _drop("crew_decor/trackside/pillow_bale", s, side * edge, PI / 2, 1.5, -0.35)
			bales.append({"s": s, "side": side, "node": b, "next": 0.0})
			if s - last_board > 85.0 and not flag(in_canyon, s):
				last_board = s
				_drop(boards[board_i % 3], s, side * (edge + 7.0), PI + side * 0.5, 1.5, -0.4)
				board_i += 1
				# a pointing hand well before the corner
				var hand := "pointing_sign_left" if side > 0.0 else "pointing_sign"
				_drop("crew_items/track/" + hand, s - 24.0, side * (wall_at(s - 24.0) - 1.0), PI, 1.7, -0.35)
			s += 6.4
		else:
			if s - used > 34.0 and not flag(in_canyon, s):
				used = s
				for sd: float in [-1.0, 1.0]:
					_drop("crew_decor/trackside/rope_fence", s, sd * edge, PI / 2, 1.0, -0.35)
					if fmod(s, 3.0) < 1.5:
						_drop("crew_items/track/tyre_stack", s + 17.0, sd * edge, randf() * TAU, 1.3, -0.35)
						_drop("crew_items/track/grumpy_cone", s + 20.0, sd * edge, PI, 1.5, -0.35)
						_drop("crew_decor/trackside/eye_lamp", s + 9.0, sd * edge, PI - sd * 0.6, 1.1, -0.35)
			s += 6.0

# --- tunnels, bridges, lakes ----------------------------------------------------------------

func _toon(color: Color, outline := 0.22) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://game/shaders/plain.gdshader")
	m.set_shader_parameter("color", color)
	if outline > 0.0:
		var o := ShaderMaterial.new()
		o.shader = load("res://game/shaders/outline.gdshader")
		o.set_shader_parameter("width", outline)
		m.next_pass = o
	return m

func _mesh(m: Mesh, mat: Material, at: Vector3, parent: Node = self) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.position = at
	parent.add_child(n)
	return n

func _ball(r: float) -> SphereMesh:
	var b := SphereMesh.new()
	b.radius = r
	b.height = r * 2.0
	b.radial_segments = 24
	b.rings = 12
	return b

## Sweeps an outline (x = right, y = up, uv.x) along the road.
func _sweep(from: float, to: float, shape: PackedVector3Array, mat: Material, shadow := true) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := maxi(2, int((to - from) / 3.0))
	var w := shape.size()
	for i in rows + 1:
		var s := from + (to - from) * i / rows
		for q in shape:
			st.set_uv(Vector2(q.z, s))
			st.add_vertex(point(s, q.x) + Vector3.UP * q.y)
	for i in rows:
		for k in w - 1:
			var a := i * w + k
			for v: int in [a, a + 1, a + w, a + 1, a + w + 1, a + w]:
				st.add_index(v)
	st.generate_normals()
	var m := _mesh(st.commit(), mat, Vector3.ZERO)
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _make_set_pieces() -> void:
	for l in lakes:
		var disc := CylinderMesh.new()
		disc.top_radius = l.y + 34.0
		disc.bottom_radius = l.y + 34.0
		disc.height = 0.1
		disc.radial_segments = 48
		_mesh(disc, _mat("water", {"col_a": water_a, "col_b": water_b, "flow": water_flow}), Vector3(l.x, WATER, l.z)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in caves:
		var a := c.x * length
		var b := c.y * length
		var arch: PackedVector3Array = []
		for i in 29:
			var u := i / 28.0
			var g := lerpf(-0.13, PI + 0.13, u)
			arch.append(Vector3(cos(g) * TUBE, 1.6 + sin(g) * TUBE, u))
		_sweep(a - 1.5, b + 1.5, arch, _mat("tube", {"kind": cave_kind, "col_a": cave_a, "col_b": cave_b}))
		for sd: float in [-1.0, 1.0]:
			_sweep(a - 3.0, b + 3.0, [Vector3(sd * (half_width - 0.1), 0.02, 0), Vector3(sd * (TUBE + 1.0), 0.02, 0)], _toon(rock_b, 0.0), false)
		_gate(a, -1.0)
		_gate(b, 1.0)
		# something is awake in there
		var s := a + 14.0
		var i := 0
		while s < b - 12.0:
			var g := [0.75, 2.3, 1.5][i % 3] as float
			_eyes(point(s, cos(g) * (TUBE - 0.4)) + Vector3.UP * (1.6 + sin(g) * (TUBE - 0.4)), -forward_at(s), 1.0)
			s += 15.0
			i += 1
	for c in bridges:
		var a := c.x * length - 4.0
		var b := c.y * length + 4.0
		var h := half_width
		_sweep(a, b, [Vector3(-h, 0, 0), Vector3(-h - 0.8, 0, 0), Vector3(-h - 0.8, -2.2, 0), Vector3(-h + 3, -3.4, 0), Vector3(h - 3, -3.4, 0), Vector3(h + 0.8, -2.2, 0), Vector3(h + 0.8, 0, 0), Vector3(h, 0, 0)], _toon(rock_a, 0.0))
		for sd: float in [-1.0, 1.0]:
			for rail: Array in [[1.0, kerb_a], [2.2, kerb_b]]:
				var ring: PackedVector3Array = []
				for k in 9:
					ring.append(Vector3(sd * (h + 0.35) + cos(k * TAU / 8) * 0.28, rail[0] + sin(k * TAU / 8) * 0.28, 0))
				_sweep(a, b, ring, _toon(rail[1], 0.12))
		var post := CylinderMesh.new()
		post.top_radius = 0.4
		post.bottom_radius = 0.5
		post.height = 3.4
		var pm := _toon(Color("ffb52e"))
		var s := a
		while s <= b:
			for sd: float in [-1.0, 1.0]:
				_mesh(post, pm, point(s, sd * (h + 0.35)) + Vector3.UP * 1.4)
			s += 9.0
		s = a + 14.0
		while s < b - 8.0:
			for sd: float in [-1.0, 1.0]:
				var top := point(s, sd * 7.0) - Vector3.UP * 2.6
				var foot := height_at(top.x, top.z) - 2.0
				if top.y - foot < 5.0 or _over_road(top, s):
					continue
				var leg := CylinderMesh.new()
				leg.top_radius = 1.3
				leg.bottom_radius = 1.9
				leg.height = top.y - foot
				_mesh(leg, _toon(kerb_a if sd > 0 else kerb_b), Vector3(top.x, (top.y + foot) / 2, top.z))
			s += 24.0

## The two biggest criers get proper waterfalls.
func _make_tear_falls() -> void:
	for h: Node3D in $Landmarks.get_children():
		if not h.name.begins_with("CryingHill"):
			continue
		var path := [Vector2(9.6, 13.4), Vector2(12.4, 13.0), Vector2(15.2, 9.0), Vector2(16.8, 3.5), Vector2(17.6, -3.0)]
		for sd: float in [-1.0, 1.0]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var run := 0.0
			for i in path.size():
				if i > 0:
					run += path[i].distance_to(path[i - 1])
				for x: float in [-1.0, -0.5, 0.5, 1.0]:
					st.set_uv(Vector2(x * 0.5 + 0.5, run))
					st.add_vertex(Vector3(sd * 6.3 + x * (1.5 + i * 0.35), path[i].y, path[i].x - absf(x) * 0.5))
			for i in path.size() - 1:
				for x in 3:
					var a := i * 4 + x
					for v: int in [a, a + 1, a + 4, a + 1, a + 5, a + 4]:
						st.add_index(v)
			_mesh(st.commit(), _mat("falls", {"col_a": water_a, "col_b": water_b}), Vector3.ZERO, h).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for k in 5:
				var foam := _mesh(_ball(1.0 + (k % 3) * 0.35), _toon(Color.WHITE, 0.12), Vector3(sd * 6.3 + (k - 2) * 1.5, -0.6 if k % 2 == 0 else -0.1, 17.6 + (k % 2) * 0.9), h)
				foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _make_big_wheel() -> void:
	var r := big_wheel.y
	var foot := maxf(height_at(big_wheel.x, big_wheel.z), WATER)
	var n := Node3D.new()
	n.position = Vector3(big_wheel.x, foot + r + 6.0, big_wheel.z)
	n.rotation.y = big_wheel.w
	add_child(n)
	_wheel = Node3D.new()
	n.add_child(_wheel)
	var steel := _toon(Color("fff6df"), 0.18)
	for z: float in [-1.8, 1.8]:
		for ring: Array in [[r, 0.6, kerb_a], [r * 0.55, 0.4, kerb_b]]:
			var t := TorusMesh.new()
			t.outer_radius = ring[0]
			t.inner_radius = ring[0] - ring[1] * 2.0
			t.rings = 48
			t.ring_segments = 6
			_mesh(t, _toon(ring[2], 0.2), Vector3(0, 0, z), _wheel).rotation.x = PI / 2
		for i in 5:
			var bar := BoxMesh.new()
			bar.size = Vector3(0.6, r * 2.0 - 1.0, 0.5)
			_mesh(bar, steel, Vector3(0, 0, z), _wheel).rotation.z = i * PI / 5
	var leg := CylinderMesh.new()
	leg.top_radius = 0.9
	leg.bottom_radius = 1.4
	leg.height = r + 8.0
	for x: float in [-1.0, 1.0]:
		for z: float in [-3.4, 3.4]:
			_mesh(leg, steel, Vector3(x * r * 0.24, -r * 0.5 - 2.5, z), n).rotation.z = x * 0.42
	_mesh(_ball(2.6), _toon(Color("ffcf4d"), 0.25), Vector3.ZERO, n)
	var colors := [Color("ff5a6e"), Color("ffcf4d"), Color("4fc3ff"), Color("7dff9a"), Color("ff8be6")]
	var glow := _mat("halo", {"color": Color("ffe9b0")})
	for i in 10:
		var c := Node3D.new()
		c.name = "Cabin%d" % i
		var g := i * TAU / 10.0
		c.position = Vector3(cos(g), sin(g), 0) * (r - 0.6)
		_wheel.add_child(c)
		var tub := CylinderMesh.new()
		tub.top_radius = 2.4
		tub.bottom_radius = 1.7
		tub.height = 2.4
		_mesh(tub, _toon(colors[i % 5], 0.2), Vector3(0, -3.4, 0), c)
		var hat := SphereMesh.new()
		hat.radius = 2.7
		hat.height = 2.7
		hat.is_hemisphere = true
		_mesh(hat, _toon(colors[(i + 2) % 5], 0.2), Vector3(0, -0.6, 0), c)
		_mesh(_ball(0.9), _toon(Color("fff6df"), 0.12), Vector3(0, -1.6, 0), c) # someone is in there
		if stars > 0.0:
			var q := QuadMesh.new()
			q.size = Vector2(8, 8)
			_mesh(q, glow, Vector3(0, 0.4, 0), c)

func _over_road(p: Vector3, own: float) -> bool:
	for i in range(0, count, 2):
		if absf(wrapf(i * step - own, -length / 2, length / 2)) > 60.0 and Vector2(pos[i].x - p.x, pos[i].z - p.z).length() < half_width + 5.0:
			return true
	return false

func _in_lake(p: Vector3) -> bool:
	for l in lakes:
		if Vector2(p.x - l.x, p.z - l.z).length() < l.y + 6.0:
			return true
	return false

## The mouth of a tunnel: a sleepy giant that has the road for breakfast.
func _gate(s: float, dir: float) -> void:
	var f := forward_at(s) * dir
	var n := Node3D.new()
	n.position = point(s)
	n.rotation.y = atan2(f.x, f.z)
	add_child(n)
	# head: a thick plate with an arch cut out
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 32
	var ring := func(u: float, out: bool, z: float) -> Vector3:
		var g := lerpf(-0.2, PI + 0.2, u)
		var rx := 26.0 if out else TUBE - 0.1
		var ry := 27.0 if out else TUBE - 0.1
		return Vector3(cos(g) * rx, 1.6 + sin(g) * ry, z)
	for i in steps:
		var u := float(i) / steps
		var v := float(i + 1) / steps
		for quad: Array in [[ring.call(u, false, 2.0), ring.call(v, false, 2.0), ring.call(u, true, 2.0), ring.call(v, true, 2.0)],
				[ring.call(u, true, 2.0), ring.call(v, true, 2.0), ring.call(u, true, -5.0), ring.call(v, true, -5.0)]]:
			for k: int in [0, 1, 2, 1, 3, 2]:
				st.add_vertex(quad[k])
	st.generate_normals()
	_mesh(st.commit(), _toon(rock_a, 0.35), Vector3.ZERO, n)
	# lips
	var lip := SurfaceTool.new()
	lip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps + 1:
		var g := lerpf(-0.13, PI + 0.13, float(i) / steps)
		for k in 9:
			var h := k * TAU / 8
			var rr := TUBE + 0.7 + cos(h) * 1.5
			lip.add_vertex(Vector3(cos(g) * rr, 1.6 + sin(g) * rr, 2.4 + sin(h) * 1.5))
	for i in steps:
		for k in 8:
			var a := i * 9 + k
			for v: int in [a, a + 9, a + 1, a + 1, a + 9, a + 10]:
				lip.add_index(v)
	lip.generate_normals()
	_mesh(lip.commit(), _toon(cave_a, 0.3), Vector3.ZERO, n)
	var tooth := BoxMesh.new()
	tooth.size = Vector3(2.4, 2.2, 0.9)
	var white := _toon(Color("fff6df"), 0.2)
	for i in range(-2, 3):
		var x := i * 2.8
		_mesh(tooth, white, Vector3(x, 1.6 + sqrt(TUBE * TUBE - x * x) - 1.0, 2.0), n)
	_eyes(n.to_global(Vector3(0, 21.0, 2.5)) if n.is_inside_tree() else Vector3.ZERO, f, 3.6)

func _eyes(at: Vector3, look: Vector3, r: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = atan2(look.x, look.z)
	add_child(n)
	for sd: float in [-1.0, 1.0]:
		_mesh(_ball(r), _toon(Color("fffaf0"), r * 0.07), Vector3(sd * r * 1.25, 0, 0), n)
		_mesh(_ball(r * 0.55), _toon(Color("1d1230"), 0.0), Vector3(sd * r * 1.15, -r * 0.18, r * 0.58), n)
		_mesh(_ball(r * 0.16), _toon(Color.WHITE, 0.0), Vector3(sd * r * 1.15 + r * 0.2, r * 0.06, r * 1.04), n)
		var lid := SphereMesh.new()
		lid.radius = r * 1.1
		lid.height = r * 1.1
		lid.is_hemisphere = true
		_mesh(lid, _toon(rock_b, r * 0.05), Vector3(sd * r * 1.25, r * 0.02, 0), n).rotation = Vector3(0.12, 0, -sd * 0.14)

func _make_avenues() -> void:
	for a in avenues:
		var list: Array = a.scenes
		var s: float = a.from * length
		var i := 0
		while s < a.to * length:
			for sd: float in [-1.0, 1.0]:
				if a.sides != 0 and a.sides != int(sd):
					continue
				var lat: float = sd * (half_width + SHOULDER + a.off + (0.0 if a.face else a.size * 1.2) + randf_range(0.0, 1.5) * (0.0 if a.face else 2.0))
				var at: float = s + (0.0 if a.face else randf_range(-0.3, 0.3) * a.gap)
				var p := point(at, lat)
				var u := clampi(int((p.x - _origin.x) / CELL), 0, _gw - 1)
				var v := clampi(int((p.z - _origin.y) / CELL), 0, _gd - 1)
				if _near_any[v * _gw + u] < absf(lat) - 6.0:
					continue # another bit of road is in the way
				var size: float = a.size * (1.0 if a.face else randf_range(0.8, 1.25))
				var path: String = list[(i + (1 if sd > 0 else 0)) % list.size()]
				var n := _drop(path, at, lat, sd * PI / 2 if a.face else PI + sd * randf_range(0.2, 1.0), size)
				n.position.y = maxf(height_at(p.x, p.z), WATER if _in_lake(p) else -99.0) - 0.25 * size
				if n is CrewDecor:
					for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
						mi.visibility_range_end = 330.0 if a.size > 2.0 else 210.0
			i += 1
			s += a.gap * (1.5 if Game.lite and not a.face else 1.0)

## Big arrows on the tarmac before a corner. side = +1 when the road bends left.
func _paint_arrows(s: float, side: float) -> void:
	if flag(on_bridge, s) or flag(on_bridge, s + 14.0):
		return
	for r in ramps:
		if absf(wrapf(s - r.x * length, -length / 2, length / 2)) < 26.0:
			return
	for i in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := s + i * 6.0
		for x in 7:
			for y in 2:
				st.set_uv(Vector2(x / 6.0, y))
				st.add_vertex(point(a + y * 4.4, (x - 3) * 1.5) + Vector3.UP * 0.035)
		for x in 6:
			for v: int in [0, 2, 1, 1, 2, 3]:
				st.add_index(x * 2 + v)
		var m := _mesh(st.commit(), _mat("paint", {"side": side, "delay": i / 3.0, "color": kerb_b if cave_kind != 1 else kerb_a}), Vector3.ZERO)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 190.0

func squish_near(s: float, side: float) -> void:
	for b in bales:
		if b.side == side and absf(wrapf(b.s - s, -length * 0.5, length * 0.5)) < 5.0:
			var now := Time.get_ticks_msec() / 1000.0
			if now > b.next:
				b.next = now + 0.5
				b.node.play("Squish")

## Grass and flowers right beside the kerb, where you notice them. A few hundred per draw call.
func _make_verge() -> void:
	var painter := CrewMeadow.new()
	var kinds := [painter._paint(CrewMeadow.GRASS), painter._paint(CrewMeadow.FLOWERS)]
	painter.free()
	for m: ArrayMesh in kinds:
		for i in m.get_surface_count():
			var old := m.surface_get_material(i)
			var params := {"ink": not old is ShaderMaterial}
			if old is ShaderMaterial:
				params.tex = old.get_shader_parameter("tex")
			m.surface_set_material(i, _mat("sway", params))
	var rng := RandomNumberGenerator.new()
	rng.seed = title.hash()
	var per_chunk := clampi(int(meadow_count * 0.03), 8, 70)
	var from := 0.0
	while from < length:
		for kind in 2:
			var spots: Array[Transform3D] = []
			var mid := point(from + 20.0)
			for i in per_chunk / (1 if kind == 0 else 3):
				var s := from + rng.randf() * 40.0
				var lat := (half_width + 1.4 + pow(rng.randf(), 1.6) * 24.0) * (1.0 if rng.randf() < 0.5 else -1.0)
				if flag(in_cave, s) or flag(on_bridge, s):
					continue
				var p := point(s, lat)
				var u := clampi(int((p.x - _origin.x) / CELL), 0, _gw - 1)
				var v := clampi(int((p.z - _origin.y) / CELL), 0, _gd - 1)
				if _near_any[v * _gw + u] < half_width + 2.0 and absf(lat) > half_width + 8.0:
					continue
				p.y = height_at(p.x, p.z) - 0.05
				if absf(height_at(p.x + 2.0, p.z) - p.y) > 1.6:
					continue
				spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.0, 1.9)), p - mid))
			if spots.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = kinds[kind]
			mm.instance_count = spots.size()
			for i in spots.size():
				mm.set_instance_transform(i, spots[i])
			var n := MultiMeshInstance3D.new()
			n.multimesh = mm
			n.position = mid
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.visibility_range_end = 150.0
			add_child(n)
		from += 40.0

# --- plants and pebbles, placed by the crew_decor tools --------------------------------------

func _make_scenery() -> void:
	var mid := _origin + Vector2(_gw, _gd) * CELL / 2
	var size := Vector2(_gw, _gd) * CELL - Vector2.ONE * 90
	var clear_edge := half_width + SHOULDER + 5.0
	var trees := CrewScatter.new()
	trees.scenes = forest
	trees.count = forest_count
	trees.spacing = 9.0
	trees.scale_range = Vector2(1.1, 2.1)
	trees.road_clearance = clear_edge + 2.0
	var small := CrewScatter.new()
	small.scenes = small_decor
	small.count = small_count
	small.spacing = 6.0
	small.scale_range = Vector2(1.0, 1.9)
	small.road_clearance = clear_edge
	var grass := CrewMeadow.new()
	grass.count = meadow_count
	grass.scale_range = Vector2(1.0, 1.8)
	grass.road_clearance = half_width + 1.5
	for w: CrewScatter in [trees, small, grass]:
		w.random_seed = title.hash() % 1000
		w.road = $Road
		w.area = size
		w.position = Vector3(mid.x, 0, mid.y)
		add_child(w)
		w.child_entered_tree.connect(func(c: Node) -> void:
			if c is CrewDecor:
				c.draw_distance = 240.0 if w == trees else 130.0)
		await w.scatter()
		if not is_inside_tree():
			return
	_clear_landmarks([trees, small])
	if Game.lite:
		_go_light()

## Phones: draw things later, and no shadow pass at all (karts keep a round one).
func _go_light() -> void:
	sun.shadow_enabled = false
	for n: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		if n.visibility_range_end > 0.0:
			n.visibility_range_end *= 0.6

## Trees must not grow through houses and hills.
func _clear_landmarks(groups: Array) -> void:
	const FOOT := {"Cry": 17.0, "Bur": 10.0, "Tea": 8.0, "Sne": 5.0}
	for l: Node3D in $Landmarks.get_children():
		var key := String(l.name).left(3)
		if not FOOT.has(key) or String(l.name).begins_with("CryingCloud"):
			continue
		for g: Node in groups:
			for c: Node3D in g.get_children():
				if Vector2(c.global_position.x - l.position.x, c.global_position.z - l.position.z).length() < FOOT[key] * l.scale.x + 3.0:
					c.queue_free()
